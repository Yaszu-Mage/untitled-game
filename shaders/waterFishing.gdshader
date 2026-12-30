shader_type canvas_item;
render_mode unshaded;

uniform sampler2D mask : filter_nearest;
uniform vec2 canvas_size = vec2(32.0,64.0);
uniform float pad = 24.0;
uniform float surface[128];
uniform vec2 drops[48];
uniform int drop_count = 0;

uniform vec4 water_color : source_color = vec4(0.20,0.55,0.95,0.75);
uniform vec4 deep_color : source_color = vec4(0.10,0.30,0.75,0.85);
uniform vec4 foam_color : source_color = vec4(0.80,0.95,1.00,0.95);

void fragment() {
	vec2 p = floor(UV * (canvas_size + 2.0 * pad) - pad);
	vec4 col = vec4(0.0);
	
	if (all(greaterThanEqual(p,vec2(0.0))) && all(lessThan(p,canvas_size)) && texelFetch(mask,ivec2(p),0).r > 0.5) {
		float depth = p.y + 0.5 - surface[int(p.x)];
		if (depth >= 0.0) {
			col = mix(water_color,deep_color, floor(clamp(depth/ 24.0, 0.0, 1.0) * 4.0) / 4.0);
			if (depth < 1.0) {
				col = foam_color;
			} else if (depth < 4.0 && mod(p.x + floor(TIME * 3.0),7.0) < 2.0 && depth >= 2.0 && depth < 3.0) {
				col = mix(col,foam_color, 0.5);
			}
		}
	}
	for (int i = 0; i < drop_count; i++) {
		if (p == floor(drops[i])) {
			col = mix(water_color, foam_color, 0.35);
		}
	}

	COLOR = col;
}
