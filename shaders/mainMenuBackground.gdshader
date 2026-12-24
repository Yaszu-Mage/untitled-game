shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float zoom : hint_range(0.1, 10.0) = 2.0;
uniform vec4 dye : source_color = vec4(0.55, 0.1, 0.8, 1.0);

void fragment() {
	vec2 uv = (UV - 0.5) / zoom + 0.5;
	float shape = texture(TEXTURE, fract(uv)).a;
	COLOR = vec4(dye.rgb, shape * dye.a);
}
