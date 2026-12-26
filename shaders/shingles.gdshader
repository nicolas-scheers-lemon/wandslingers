shader_type spatial;
// Overlapping round shingles that follow the slope of a roof. Around a spire they narrow towards the tip.

uniform vec3 color : source_color = vec3(0.12, 0.34, 0.34);
uniform vec3 moss : source_color = vec3(0.2, 0.36, 0.14);
uniform vec2 size = vec2(0.62, 0.5);
uniform float around = 0.0; // how many fit round a spire; 0 for a flat roof

varying vec3 place;
varying vec3 facing;
varying vec3 own;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	own = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p;
	if (around > 0.0) {
		p = vec2((atan(own.x, own.z) / TAU + 0.5) * around, -own.y / size.y);
	} else {
		vec3 n = normalize(facing);
		vec3 down = vec3(0.0, -1.0, 0.0) + n * n.y;
		down = length(down) > 0.05 ? normalize(down) : vec3(0.0, 0.0, 1.0);
		p = vec2(dot(place, normalize(cross(down, n))), dot(place, down)) / size;
	}
	float row = floor(p.y);
	float low = p.y - row;
	float x = p.x + 0.5 * mod(row, 2.0);
	float bow = (1.0 - sqrt(max(0.0, 1.0 - pow(2.0 * fract(x) - 1.0, 2.0)))) * 0.6;
	float rim = 1.0 - bow - low; // how far above the round lower edge
	float covered = 0.0;
	if (rim < 0.0) { // past it you see the next row, in the shadow of this one
		covered = 1.0;
		row += 1.0;
		x = p.x + 0.5 * mod(row, 2.0);
	}
	if (around > 0.0) {
		x = mod(x, around);
	}
	float luck = hash(vec2(floor(x), row));
	vec3 tile = mix(color, moss, step(0.86, luck)) * (0.6 + 0.7 * hash(vec2(row, floor(x) + 7.0)));
	tile *= covered > 0.5 ? 0.38 : mix(1.35, 0.75, smoothstep(0.03, 0.16, rim)) * (0.7 + 0.45 * low);
	ALBEDO = tile;
	ROUGHNESS = 0.85;
}
