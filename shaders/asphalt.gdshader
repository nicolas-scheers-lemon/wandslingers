shader_type spatial;
// A street that has been dug up and filled in more than once, a little after the rain.
#include "grit.gdshaderinc"

uniform bool lanes = false;  // a road that goes somewhere, and not a crossing

varying vec3 place;  // from the middle of the deck, so the lines run along it
varying vec3 facing;
varying flat vec2 where;

void vertex() {
	place = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	facing = NORMAL;
	where = floor(MODEL_MATRIX[3].xz);
}

// 1 inside a rectangle, and how near its rim
vec2 patch_(vec2 p, vec2 mid, vec2 half_) {
	vec2 d = half_ - abs(p - mid);
	float in_ = min(d.x, d.y);
	return vec2(step(0.0, in_), 1.0 - smoothstep(0.03, 0.07, abs(in_)));
}

float line(float at, float wide) {
	return 1.0 - smoothstep(wide * 0.5 - 0.015, wide * 0.5 + 0.015, abs(at));
}

void fragment() {
	vec2 p = place.xz;
	vec2 own = p + where * 0.37;
	if (abs(facing.y) < 0.6) {  // the slab under it, in layers
		float along = abs(facing.x) > abs(facing.z) ? place.z : place.x;
		vec3 c = place.y > -0.32 ? vec3(0.1, 0.1, 0.13) : vec3(0.27, 0.27, 0.32);
		c *= 0.65 + 0.6 * grime(vec2(along * 1.3, place.y * 0.6) + where);
		ALBEDO = c * (1.0 - 0.45 * step(0.985, fract(along / 2.75)));
		ROUGHNESS = 0.95;
	} else {
		float big = grime(own * 0.35);
		float grain = speck(floor(own * 26.0));
		vec3 c = vec3(0.105, 0.108, 0.135) * (0.75 + 0.5 * big);
		c *= 0.8 + 0.4 * grain;
		c = mix(c, vec3(0.3, 0.3, 0.35), 0.5 * step(0.965, grain));  // the stones in it
		// Where somebody needed to get at a pipe
		float r = speck(where);
		vec2 dug = patch_(p, vec2(-3.4 + r * 2.0, 1.2 + r * 3.0), vec2(1.5, 0.8 + r));
		vec2 trench = patch_(p, vec2(3.2 - r * 1.4, 0.0), vec2(0.42, 30.0));
		vec2 other = patch_(p, vec2(2.0 + r * 3.0, -4.6 + r), vec2(0.9, 1.3));
		c *= 1.0 - 0.35 * dug.x + 0.35 * trench.x - 0.28 * other.x;
		float tar = max(max(dug.y, trench.y), other.y);
		// Cracks, filled with tar
		vec2 bend = vec2(patches(own * 1.7), patches(own * 1.7 + 31.0)) - 0.5;
		float crack = abs(patches(own * 0.42 + bend * 0.35 + 11.0) - 0.5);
		tar = max(tar, (1.0 - smoothstep(0.006, 0.014, crack)) * step(0.5, patches(own * 0.3 + 50.0)));
		c = mix(c, vec3(0.035, 0.035, 0.05), tar * 0.85);
		// Tyres
		float arc = length(p - vec2(-7.5, 5.5)) - 7.6;
		float tread = line(arc, 0.24) + line(arc - 1.5, 0.24);
		tread *= smoothstep(0.35, 0.6, patches(p * 0.45 + where)) * (0.6 + 0.4 * step(0.5, fract(arc * 13.0)));
		c *= 1.0 - 0.5 * clamp(tread, 0.0, 1.0);
		if (lanes) {
			float paint = line(p.x, 0.14) * step(0.45, fract(p.y / 3.0)) + line(abs(p.x) - 4.4, 0.14);
			paint *= smoothstep(0.24, 0.46, grime(own * 3.1)) * (0.75 + 0.25 * grain);
			c = mix(c, vec3(0.62, 0.62, 0.66), clamp(paint, 0.0, 1.0) * 0.9);
		}
		float wet = smoothstep(0.585, 0.62, grime(own * 0.42 + 4.0));
		ALBEDO = c * (1.0 - 0.45 * wet);
		ROUGHNESS = mix(0.88, 0.14, wet);
		SPECULAR = mix(0.35, 0.9, wet);
		EMISSION = wet * vec3(0.05, 0.012, 0.06) * (0.6 + 0.8 * patches(own * vec2(2.5, 0.5) + TIME * 0.15));  // the signs, upside down
	}
}
