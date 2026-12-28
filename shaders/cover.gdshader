shader_type spatial;
// Cast iron in the road, worn bright by shoes and tyres.
#include "grit.gdshaderinc"

uniform int which = 0;  // cherry blossom, a monkey, waves, or the grating over a drain

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = VERTEX;
	facing = NORMAL;
}

float disc(vec2 p, vec2 at, float size) {
	return step(length(p - at), size);
}

void fragment() {
	vec2 p = place.xz * 2.0;  // -1 to 1
	float far = length(p);
	float up = 0.0;  // how high the iron is
	vec3 tint = vec3(0.3, 0.3, 0.34);
	if (which == 3) {
		up = max(step(0.42, fract(p.x * 3.5)), step(0.86, max(abs(p.x), abs(p.y))));
	} else {
		up = step(0.9, far) + step(0.74, far) * step(far, 0.86) * step(0.4, fract(atan(p.y, p.x) / 6.2831853 * 28.0));
		if (which == 0) {
			float turn = atan(p.x, p.y);
			float part = mod(turn + 0.6283, 1.2566) - 0.6283;
			vec2 leaf = far * vec2(sin(part), cos(part));
			float petal = step(length((leaf - vec2(0.0, 0.36)) * vec2(1.35, 1.0)), 0.27) * step(0.07, length(leaf - vec2(0.0, 0.66)));
			up = max(up, petal * step(0.1, far));
			tint = mix(tint, vec3(0.62, 0.26, 0.36), petal);
		} else if (which == 1) {
			vec2 q = vec2(abs(p.x), p.y);
			float head = max(disc(q, vec2(0.0, 0.0), 0.52), disc(q, vec2(0.52, 0.02), 0.19));
			float face = max(disc(q, vec2(0.17, -0.1), 0.23), disc(q, vec2(0.0, 0.18), 0.3));
			float ink = max(disc(q, vec2(0.17, -0.1), 0.075), step(abs(p.y - 0.3), 0.03) * step(q.x, 0.15));
			up = max(up, head * (1.0 - ink));
			tint = mix(tint, vec3(0.42, 0.27, 0.16), head);
			tint = mix(tint, vec3(0.66, 0.36, 0.32), face * head);
		} else {
			vec2 q = p * 3.2;
			q.x += 0.5 * mod(floor(q.y * 2.0), 2.0);
			float shell = length(vec2(fract(q.x) - 0.5, fract(q.y * 2.0) * 0.5));
			float wave = step(0.4, fract(shell * 5.0)) * step(far, 0.7);
			up = max(up, wave);
			tint = mix(tint, vec3(0.13, 0.32, 0.45), step(far, 0.7));
		}
	}
	up = clamp(up, 0.0, 1.0);
	float wear = grime(p * 2.0 + 3.0);
	ALBEDO = mix(vec3(0.03, 0.03, 0.04), tint * (0.55 + 0.6 * wear), up);
	ROUGHNESS = mix(0.95, 0.42, up);
	METALLIC = 0.35 * up;
}
