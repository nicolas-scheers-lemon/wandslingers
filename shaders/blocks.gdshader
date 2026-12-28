shader_type spatial;
// Bricks, flagstones or floorboards in world space, so any box can use it. The top may be laid in another way.

#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.4);
uniform vec3 gap : source_color = vec3(0.1);
uniform vec2 size = vec2(1.0, 0.45);
uniform int laid = 0;  // 0 in rows, 1 six-sided, 2 whatever stones there were, 3 in rings, 4 on their points, 5 as scales
uniform bool own = false;  // for things that move, or the pattern would slide over them

varying vec3 place;
varying vec3 facing;
varying flat vec2 mid;

void vertex() {
	vec3 big = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	place = own ? VERTEX * big : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = own ? NORMAL : normalize(MODEL_NORMAL_MATRIX * NORMAL);
	mid = own ? vec2(0.0) : MODEL_MATRIX[3].xz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// x: how far to the nearest gap, y: which stone, from 0 to 1
vec2 rows(vec2 p, vec2 big) {
	p /= big;
	float row = floor(p.y);
	p.x += hash(vec2(row, 3.0));
	vec2 f = fract(p);
	return vec2(min(min(f.x, 1.0 - f.x) * big.x, min(f.y, 1.0 - f.y) * big.y), hash(vec2(floor(p.x), row)));
}

vec2 six(vec2 p, float wide) {
	vec2 s = vec2(1.0, 1.7320508);
	p /= wide;
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 at = dot(a, a) < dot(b, b) ? a : b;
	vec2 far = abs(at);
	return vec2((0.5 - max(far.x, dot(far, vec2(0.5, 0.8660254)))) * wide, hash(floor((p - at) * 2.0 + 0.5)));
}

vec2 crazy(vec2 p, float wide) {
	p /= wide;
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	float which = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = distance(p, c + 0.15 + 0.7 * vec2(hash(c), hash(c + 17.0)));
			if (d < first) {
				second = first;
				first = d;
				which = hash(c + 5.0);
			} else {
				second = min(second, d);
			}
		}
	}
	return vec2((second - first) * 0.5 * wide, which);
}

vec2 rings(vec2 p, vec2 big) {
	float out_ = length(p) / big.y;
	float ring = floor(out_);
	float many = max(1.0, floor(6.2832 * (ring + 0.5) * big.y / big.x));
	float along = (atan(p.x, p.y) / 6.2832 + 0.5) * many + hash(vec2(ring, 9.0));
	vec2 f = vec2(fract(along), fract(out_));
	float side = ring < 0.5 ? 1.0 : min(f.x, 1.0 - f.x) * 6.2832 * length(p) / many;
	return vec2(min(side, min(f.y, 1.0 - f.y) * big.y), ring < 0.5 ? 0.9 : hash(vec2(mod(floor(along), many), ring)));
}

vec2 scales(vec2 p, float wide) {
	p /= wide;
	float row = ceil((p.y - 0.5) / 0.25);
	for (int i = 0; i < 4; i++) {
		float side = mod(row, 2.0) * 0.5;
		float col = floor(p.x - side + 0.5);
		float d = length(p - vec2(col + side, row * 0.25));
		if (d < 0.5) {
			float band = min(abs(d - 0.34), abs(d - 0.18));
			return vec2(min(0.5 - d, band) * wide, 0.25 + 0.5 * hash(vec2(col, row)) + (d < 0.18 ? 0.2 : 0.0));
		}
		row += 1.0;
	}
	return vec2(0.0);
}

void fragment() {
	vec3 n = abs(facing);
	vec2 stone;
	if (n.y > 0.6) {
		if (laid == 1) {
			stone = six(place.xz, size.x);
		} else if (laid == 2) {
			stone = crazy(place.xz, size.x);
		} else if (laid == 3) {
			stone = rings(place.xz - mid, size);
		} else if (laid == 4) {
			stone = rows(mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * place.xz, size);
		} else if (laid == 5) {
			stone = scales(place.xz, size.x);
		} else {
			stone = rows(place.zx, size);
		}
	} else {
		stone = rows(n.x > n.z ? place.zy : place.xy, size);
	}
	vec2 flat_ = n.y > 0.6 ? place.xz : n.x > n.z ? place.zy : place.xy;
	float wear = mix(0.74, 1.12, smoothstep(0.28, 0.7, grime(flat_ * 1.7)));
	ALBEDO = mix(gap, color * (0.75 + 0.45 * stone.y) * wear, smoothstep(0.012, 0.035, stone.x + 0.012 * (patches(flat_ * 14.0) - 0.5)));
	ROUGHNESS = 0.95;
}
