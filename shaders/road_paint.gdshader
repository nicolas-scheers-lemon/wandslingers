shader_type spatial;
// White paint that thousands of people walk over.
#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.74, 0.75, 0.8);

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float left = smoothstep(0.27, 0.42, grime(place.xz * 2.6)) * (0.82 + 0.18 * speck(floor(place.xz * 26.0)));
	ALBEDO = mix(vec3(0.12, 0.12, 0.15), color, left);
	EMISSION = color * 0.07 * left;
	ROUGHNESS = 0.85;
}
