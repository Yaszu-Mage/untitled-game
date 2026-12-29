shader_type spatial;
render_mode blend_add, unshaded;

uniform sampler2D base_texture : source_color, filter_nearest;
uniform vec3 target_color : source_color = vec3(1.0, 1.0, 0.0);
uniform float tolerance : hint_range(0.0, 1.0) = 0.25;
uniform float glow_intensity : hint_range(1.0, 15.0) = 4.0;

void fragment() {
	vec4 tex_color = texture(base_texture, UV);
	
	float color_diff = distance(tex_color.rgb, target_color);
	
	if (color_diff < tolerance && tex_color.a > 0.1) {
		ALBEDO = tex_color.rgb;
		EMISSION = tex_color.rgb * glow_intensity;
		ALPHA = tex_color.a;
	} else {
		ALPHA = 0.0;
	}
}
