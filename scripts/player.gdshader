shader_type spatial;
render_mode cull_disabled, depth_draw_always;

uniform vec4 horizonColor : source_color = vec4(0.55,0.65,0.85,1.0);
uniform vec4 shallowColor : source_color = vec4(0.25,0.75,0.8,0.7);
uniform vec4 deepColor : source_color = vec4(0.05,0.2,0.4,0.95);
uniform float depth_distance = 3.0;
uniform vec4 foamColor : source_color = vec4(1.0);
uniform float foamDistance = 0.6;
uniform float foamCutoff = 0.5;
uniform sampler2D noiseText : repeat_enable;
uniform sampler2D normalTex : hint_normal, repeat_enable;
uniform vec2 scrolldirA = vec2(0.03, 0.02);
uniform vec2 scrolldirB = vec2(-0.02,0.035);
uniform float noiseScale = 0.15;
uniform float waveHeight = 0.25;
uniform float waveSpeed = 1.0;
uniform float waveFreq = 1.5;
uniform float fadeStart = 150.0;
uniform float fadeEnd = 190.0;
uniform float refractionStrength = 0.03;

uniform sampler2D depthTex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screenTex : hint_screen_texture, repeat_disable, filter_linear;

varying vec3 world_pos;
uniform float wave_time = 0.0;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	float w = sin(world_pos.x * waveFreq + wave_time * waveSpeed) + sin(world_pos.z * waveFreq * 0.8 + wave_time * waveSpeed * 1.3);
	float dist = distance(world_pos.xz,CAMERA_POSITION_WORLD.xz);
	float waveFade = 1.0 - smoothstep(fadeStart * 0.3, fadeStart, dist);
	VERTEX.y += w * waveHeight * waveFade;
	// Called for every vertex the material is visible on.
}

float linerarizeDepth(float raw, vec2 screen_uv, mat4 inv_proj) {
	vec3 ndc = vec3(screen_uv * 2.0 - 1.0, raw);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = raw * 2.0 - 1.0;
#endif
	vec4 view = inv_proj * vec4(ndc,1.0);
	view.xyz /= view.w;
	return -view.z;
}
void fragment() {
	vec2 uv_a = world_pos.xz * noiseScale + TIME * scrolldirA;
	vec2 uv_b = world_pos.xz * noiseScale * 1.7 + TIME * scrolldirB;
	vec3 n = mix(texture(normalTex, uv_a).rgb, texture(normalTex, uv_b).rgb,0.5);
	NORMAL_MAP = n;
	
	
	
	float rawDepth = texture(depthTex, SCREEN_UV).r;
	float sceneDepth = linerarizeDepth(rawDepth, SCREEN_UV,INV_PROJECTION_MATRIX);
	float waterDepth = linerarizeDepth(FRAGCOORD.z, SCREEN_UV, INV_PROJECTION_MATRIX);
	float depthdiff = sceneDepth - waterDepth;
	depthdiff = max(depthdiff,0.0);
	
	if (rawDepth <= 0.0001 || isnan(depthdiff) || isinf(depthdiff)) {
	depthdiff = 1000.0;
	}

	float depthT = clamp(depthdiff / depth_distance, 0.0,1.0);
	vec4 water_col = mix(shallowColor,deepColor,depthT);
	
	vec2 distortion = (n.xy * 2.0 - 1.0) * refractionStrength;
	vec3 refracted = texture(screenTex, SCREEN_UV + distortion).rgb;
	
	float foam_noise = texture(noiseText, uv_a).r;
	float edge = 1.0 - clamp(depthdiff / foamDistance,0.0,1.0);
	float has_geometry = (rawDepth > 0.0001) ? 1.0 : 0.0;
	
	float foam_mask = clamp(1.0 - depthdiff / foamDistance, 0.0, 1.0);
	float foam = step(foamCutoff, foam_mask * foam_noise + foam_mask * 0.5) * has_geometry;
	vec3 col = mix(refracted,water_col.rgb,water_col.a);
	float edgeDist = distance(world_pos.xz,CAMERA_POSITION_WORLD.xz);
	float fade = smoothstep(fadeStart, fadeEnd, edgeDist);
	
	ALBEDO = col * (1.0-fade);
	EMISSION = horizonColor.rgb * fade;
	SPECULAR = mix(0.6,0.0,fade);
	ROUGHNESS = 0.1;
}

void light() {
	float ndl = dot(NORMAL,LIGHT) * ATTENUATION;
	float band = smoothstep(0.0,0.01,ndl);
	DIFFUSE_LIGHT += LIGHT_COLOR * band;
}
