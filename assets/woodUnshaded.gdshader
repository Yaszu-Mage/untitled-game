shader_type spatial;
render_mode unshaded;
uniform sampler2D noise2d : repeat_enable, filter_nearest;
uniform vec3 color : source_color;


void vertex() {
	// Called for every vertex the material is visible on.
}

void fragment() {
	vec4 wood = texture(noise2d,UV);
	ALBEDO = wood.rgb * color;
	// Called for every pixel the material is visible on.
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
