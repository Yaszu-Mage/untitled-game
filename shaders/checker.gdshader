shader_type spatial;

uniform float scale : hint_range(0.5,20.0) = 1.0;
uniform vec4 colorA : source_color = vec4(0.85,0.85,0.85,1.0);
uniform vec4 colorB : source_color = vec4(0.25,0.25,0.25,1.0);

varying vec3 worldPos;


void vertex() {
	worldPos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = floor(worldPos * scale);
	float parity = mod(p.x + mod(p.y + mod(p.z, 2.0), 2.0), 2.0);
	ALBEDO = mix(colorA, colorB, parity).rgb;
	// Called for every pixel the material is visible on.
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
