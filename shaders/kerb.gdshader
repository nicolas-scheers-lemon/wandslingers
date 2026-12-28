shader_type spatial;
// Kerbstones. Every stone has a colour of its own; this makes them old.
#include "grit.gdshaderinc"

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz + place.y * vec2(1.3, 0.7);
	vec3 c = COLOR.rgb * (0.62 + 0.62 * grime(p * 2.2));
	c *= 0.88 + 0.24 * speck(floor(p * 26.0));
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
