shader_type spatial;
render_mode cull_disabled;
// White cliffs: soft blocky chalk with lines of flint in it, weed where the spray gets, and turf on top.
// The colour's alpha says what it is: 1 is a rock face, less is anything without lines in it.

#include "grit.gdshaderinc"

varying vec3 at;
varying vec3 up;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 own = pow(COLOR.rgb, vec3(2.2));
	vec3 g = (floor(at / 0.1) + 0.5) * 0.1;
	vec2 flat_ = g.xz;
	if (COLOR.a < 0.97 || normalize(up).y > 0.7) {
		float trodden = grime(flat_ * 0.9);
		vec3 c = own * (0.55 + 0.75 * trodden) * (0.86 + 0.24 * speck(floor(flat_ * 10.0 + 0.5)));
		c *= 1.0 - 0.28 * step(0.6, patches(flat_ * 2.3 + 4.0)) * step(0.45, patches(flat_ * 5.1));
		ALBEDO = c;
	} else {
		float along = g.x + g.z * 0.8;
		vec2 face = vec2(along, g.y);
		float worn = grime(face * vec2(0.8, 1.5));
		float fine = patches(face * vec2(3.1, 4.7));
		vec3 c = own * mix(vec3(0.42, 0.42, 0.45), vec3(0.98, 0.97, 0.92), smoothstep(0.3, 0.68, worn * 0.75 + fine * 0.25));
		c *= 0.88 + 0.2 * speck(floor(face * 10.0 + 0.5));
		c *= 1.0 - 0.2 * step(0.64, patches(face * vec2(2.3, 0.3)));  // where the rain runs down
		// Flint lies in lines, a lump at a time
		float layer = g.y + 0.35 * sin(along * 0.17) + 0.3 * patches(vec2(along * 0.6, 3.0));
		float row = floor(layer / 2.7);
		float in_row = abs(fract(layer / 2.7) - 0.5) * 2.7;
		float lump = patches(vec2(along * 3.4, row * 5.0));
		c = mix(c, vec3(0.07, 0.075, 0.095), step(in_row, 0.16 * (lump - 0.45) / 0.55) * step(0.6, lump) * 0.8);
		c *= 1.0 - 0.35 * step(abs(in_row - 0.7), 0.05) * step(0.55, patches(vec2(along * 1.3, row * 3.0 + 9.0)));  // a seam
		float spray = 0.25 + 0.9 * patches(vec2(along * 0.5, 1.0)) + 0.7 * patches(vec2(along * 2.3, 5.0));
		c = mix(c, vec3(0.12, 0.16, 0.1) * (0.35 + 1.1 * fine), step(g.y, spray) * step(0.42, worn));
		ALBEDO = c;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
