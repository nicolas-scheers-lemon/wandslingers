shader_type spatial;
// Old masonry in world space, with snow lying on whatever faces up.
#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.36, 0.4, 0.47);
uniform vec3 gap : source_color = vec3(0.12, 0.14, 0.19);
uniform vec3 snow_color : source_color = vec3(0.66, 0.76, 0.92);
uniform vec2 size = vec2(1.1, 0.5);
uniform float snow = 0.6; // how much of it is covered

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float luck(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 n = abs(facing);
	vec2 p = (n.y > 0.6 ? place.zx : (n.x > n.z ? place.zy : place.xy)) / size;
	float row = floor(p.y);
	p.x += luck(vec2(row, 3.0));
	vec2 f = fract(p);
	float edge = min(min(f.x, 1.0 - f.x) * size.x, min(f.y, 1.0 - f.y) * size.y);
	vec3 stone = mix(gap, color * (0.7 + 0.45 * luck(vec2(floor(p.x), row))), smoothstep(0.012, 0.04, edge));
	stone *= 0.75 + 0.45 * patches(place.xz * 3.0 + place.y * 2.3);
	float drift = 0.65 * patches(place.xz * 0.42 + 7.0) + 0.35 * patches(place.xz * 2.1);
	float white = smoothstep(0.35, 0.65, facing.y) * smoothstep(0.02, 0.1, drift - (1.0 - snow));
	vec3 snowy = snow_color * (0.8 + 0.25 * patches(place.xz * 0.9)) * (0.94 + 0.1 * patches(place.xz * 11.0));
	ALBEDO = mix(stone, snowy, white);
	ROUGHNESS = 0.95;
}
