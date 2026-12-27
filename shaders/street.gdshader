shader_type spatial;
// Cobbles down the middle, slabs for the pavements, and puddles that catch the light of the signs.
#include "grit.gdshaderinc"

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	bool road = place.x > -7.9 && place.x < 9.3;
	vec2 size = road ? vec2(0.42, 0.3) : vec2(1.0, 1.0);
	vec2 p = place.xz / size;
	p.x += 0.5 * mod(floor(p.y), 2.0);
	vec2 f = fract(p);
	float edge = min(min(f.x, 1.0 - f.x) * size.x, min(f.y, 1.0 - f.y) * size.y);
	vec3 stone = (road ? vec3(0.21, 0.21, 0.25) : vec3(0.3, 0.29, 0.31)) * (0.65 + 0.6 * speck(floor(p)));
	vec3 c = mix(vec3(0.06, 0.06, 0.08), stone, smoothstep(0.01, 0.05, edge));
	c *= 0.7 + 0.5 * grime(place.xz * 0.8);
	float curb = min(abs(place.x + 7.9), abs(place.x - 9.3));
	c = mix(vec3(0.38, 0.37, 0.4), c, smoothstep(0.1, 0.13, curb));
	float wet = smoothstep(0.6, 0.68, grime(place.xz * 0.33 + 4.0));
	ALBEDO = c * (1.0 - 0.6 * wet);
	ROUGHNESS = mix(0.9, 0.12, wet);
	SPECULAR = mix(0.3, 0.9, wet);
}
