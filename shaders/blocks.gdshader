shader_type spatial;
// Bricks, flagstones or floorboards in world space, so any box can use it.

uniform vec3 color : source_color = vec3(0.4);
uniform vec3 gap : source_color = vec3(0.1);
uniform vec2 size = vec2(1.0, 0.45);

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 n = abs(facing);
	vec2 p = (n.y > 0.6 ? place.zx : (n.x > n.z ? place.zy : place.xy)) / size;
	float row = floor(p.y);
	p.x += hash(vec2(row, 3.0));
	vec2 f = fract(p);
	float edge = min(min(f.x, 1.0 - f.x) * size.x, min(f.y, 1.0 - f.y) * size.y);
	float shade = 0.75 + 0.45 * hash(vec2(floor(p.x), row));
	ALBEDO = mix(gap, color * shade, smoothstep(0.012, 0.035, edge));
	ROUGHNESS = 0.95;
}
