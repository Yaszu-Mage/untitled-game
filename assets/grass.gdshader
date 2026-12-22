shader_type spatial;
uniform vec4 sandColor : source_color = vec4(0,0,0,0);
uniform vec4 grassColor : source_color = vec4(0,0,0,0);
uniform sampler2D noiseText : repeat_enable, filter_nearest;
uniform sampler2D seaGround : repeat_enable, filter_nearest;
uniform sampler2D seaGroundNormal : repeat_enable, filter_nearest;
uniform sampler2D seaGroundORM : repeat_enable, filter_nearest;
uniform float sandThreshold = 1.0f;
const float maxSandThreshold = 1.0f + 0.2f;
uniform float seaGroundThreshold =-4.0f;
uniform float biomeBlendThreshold = 0.3;
uniform vec2 UVSCALE = vec2(24);
void vertex() {
	// Called for every vertex the material is visible on.
}
float random(vec2 uv) {
	return fract(sin(dot(uv.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}
void fragment() {
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 noise = texture(noiseText,UV).rgb;
	//if (world_pos.y >= sandThreshold) {
	//	vec3 col = mix(grassColor.rgb * noise,grassColor.rgb,0.2); 
	//	ALBEDO = col;
	//} else if (world_pos.y >= seaGroundThreshold) {
	//	vec3 col = mix(sandColor.rgb * noise,sandColor.rgb,0.6);
	//	//vec3 col = mix(mix(sandColor.rgb,texture(noiseText,UV).rgb,0.2),sandColor.rgb,0.8);
	//	ALBEDO = col;
	//} else {
	//	vec3 seaFloor = texture(seaGround,UV* UVSCALE).rgb;
	//	vec3 seaFloorNormal = texture(seaGroundNormal,UV* UVSCALE).rgb;
	//	vec3 seaFloorORM = texture(seaGroundORM,UV* UVSCALE).rgb;
	//	ALBEDO = seaFloor;
	//	NORMAL = seaFloorNormal;
	//	AO = seaFloorORM.r;
	//	ROUGHNESS = seaFloorORM.g;
	//	METALLIC = seaFloorORM.b;
	//}
	float g = smoothstep(sandThreshold - biomeBlendThreshold, sandThreshold + biomeBlendThreshold, world_pos.y);
	float s = smoothstep(seaGroundThreshold - biomeBlendThreshold, seaGroundThreshold + biomeBlendThreshold, world_pos.y);
	vec3 grass = mix(grassColor.rgb * noise, grassColor.rgb, 0.2);
	vec3 sand = mix(sandColor.rgb * noise, sandColor.rgb, 0.6);
	vec3 seaFloor = texture(seaGround,UV * UVSCALE).rgb;
	
	vec3 col = mix(seaFloor,sand,s);
	col = mix(col,grass,g);
	ALBEDO = col;
	 //Called for every pixel the material is visible on.
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
