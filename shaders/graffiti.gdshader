shader_type spatial;
// Concrete with thirty years of spray paint on it, in world space.
#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.4, 0.4, 0.42);
uniform float paint = 1.0; // how much of it is covered

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 spray(float pick) {
	vec3 cans[6] = vec3[](vec3(0.85, 0.12, 0.4), vec3(0.1, 0.6, 0.65), vec3(0.9, 0.65, 0.08), vec3(0.4, 0.2, 0.75), vec3(0.35, 0.7, 0.15), vec3(0.85, 0.3, 0.08));
	return cans[int(pick * 5.99)];
}

void fragment() {
	vec3 n = abs(facing);
	vec2 p = n.x > n.z ? place.zy : (n.y > 0.7 ? place.xz : place.xy);
	vec3 c = color * (0.65 + 0.5 * grime(p * 1.3));
	for (int i = 0; i < 3; i++) {  // fat shapes over each other, each with an outline
		float k = float(i);
		vec2 q = p * vec2(0.42 + 0.12 * k, 0.75 + 0.1 * k) + vec2(k * 13.7, k * 5.1);
		q += 0.35 * vec2(patches(p * 1.9 + k * 3.0), patches(p * 1.7 + 9.0 + k));
		float shape = patches(q) - (0.5 + 0.06 * k) - 0.5 * (1.0 - paint);
		shape -= smoothstep(2.3, 3.4, p.y);  // as high as an arm can reach
		vec3 fill = spray(speck(floor(q * 0.5) + k * 7.0));
		fill = mix(fill, fill * 1.5 + 0.1, smoothstep(0.1, 0.35, shape));
		c = mix(c, vec3(0.03, 0.02, 0.05), smoothstep(-0.05, -0.03, shape));
		c = mix(c, fill * (0.8 + 0.3 * patches(p * 6.0)), smoothstep(0.0, 0.015, shape));
	}
	float tag = abs(patches(p * vec2(1.6, 2.6) + 31.0) - 0.5);  // and a thin scribble over all of it
	c = mix(c, vec3(0.75, 0.75, 0.8), (1.0 - smoothstep(0.012, 0.022, tag)) * step(0.62, patches(p * 0.55 + 3.0)) * paint);
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
