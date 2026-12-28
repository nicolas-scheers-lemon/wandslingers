shader_type spatial;
// The face of the machine: rays, waves and lamps that run round it. Or, old: the same game painted on boards.
#include "grit.gdshaderinc"

uniform vec2 size = vec2(13.0, 20.0);
uniform vec3 one : source_color = vec3(1.0, 0.2, 0.5);
uniform vec3 two : source_color = vec3(0.15, 0.85, 1.0);
uniform float old = 0.0;

varying vec3 place;

void vertex() {
	place = VERTEX * vec3(size, 1.0);
}

void fragment() {
	vec2 at = (floor(place.xy * 9.0) + 0.5) / 9.0;
	vec2 sun = at - vec2(0.0, size.y * 0.18);
	float ray = step(0.5, fract(atan(sun.x, sun.y) / 6.2832 * 12.0 + (old > 0.5 ? 0.0 : TIME * 0.04)));
	float ring = length(sun);
	vec3 c = mix(one, two, ray) * 0.22;
	if (old > 0.5) {
		c = mix(vec3(0.5, 0.36, 0.2), vec3(0.42, 0.29, 0.16), ray) * (0.6 + 0.5 * grime(at * vec2(0.3, 2.0)));
		c = mix(c, vec3(0.5, 0.09, 0.05), step(ring, 2.6) * step(0.25, grime(at)));
		c *= 0.55 + 0.45 * step(0.05, fract(at.y / 1.4));
	} else {
		c = mix(c, mix(two, one, ray) * 0.5, step(ring, 2.6));
	}
	// waves along the foot, one behind the other
	for (int i = 0; i < 4; i++) {
		vec2 w = at + vec2(float(i) * 0.9, 0.0);
		float crest = -size.y * 0.5 + 7.5 - float(i) * 1.1;
		vec2 cell = vec2(fract(w.x / 1.8) - 0.5, 0.0) * 1.8;
		float d = length(vec2(cell.x, w.y - crest + 0.9));
		if (w.y < crest - 0.9 || d < 0.9) {
			vec3 blue = old > 0.5 ? vec3(0.1, 0.17, 0.3) : vec3(0.05, 0.12, 0.35);
			c = mix(blue * (1.0 + 0.3 * float(i)), vec3(0.75, 0.8, 0.85) * (old > 0.5 ? 0.6 : 0.8), step(0.72, d) * step(d, 0.9) + step(0.4, d) * step(d, 0.52));
		}
	}
	vec3 light = old > 0.5 ? c * 0.12 : c * 0.8;
	vec2 rim = size * 0.5 - abs(at);
	if (min(rim.x, rim.y) < 0.5) {  // lamps all round
		float along = (rim.x < rim.y ? at.y : at.x);
		float lamp = step(length(vec2(fract(along / 0.8) - 0.5, (min(rim.x, rim.y) - 0.25) / 0.8)), 0.24);
		float runs = 0.35 + 0.65 * step(0.6, fract(floor(along / 0.8) / 5.0 - TIME * 0.6));
		c = vec3(0.1, 0.03, 0.04);
		light = lamp * (old > 0.5 ? vec3(1.0, 0.55, 0.2) * 0.7 : vec3(1.0, 0.8, 0.4) * runs * 1.4);
	}
	ALBEDO = c;
	EMISSION = light;
	ROUGHNESS = 0.8;
}
