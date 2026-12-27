shader_type spatial;
// The front of an old town house, in world space: rows of windows, some of them lit.
#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.5, 0.42, 0.32);
uniform float seed = 1.0;
uniform vec2 room = vec2(2.1, 3.1);

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = abs(facing);
	vec2 wall = n.x > n.z ? place.zy : place.xy;
	vec2 cell = floor(wall / room);
	vec2 at = fract(wall / room) * room - vec2(room.x * 0.5, room.y * 0.52);
	vec2 off = abs(at);
	float luck = speck(cell + seed * 17.0);
	vec3 c = color * (0.6 + 0.5 * grime(wall * 0.6 + seed)) * (0.7 + 0.3 * smoothstep(0.0, 3.0, wall.y));
	c *= 1.0 - 0.35 * step(abs(fract(wall.y / room.y) * room.y - 0.12), 0.09);  // a ledge between the floors
	vec3 light = vec3(0.0);
	if (n.y < 0.6) {
		c = mix(c, color * 1.15, step(off.x, 0.62) * step(off.y, 1.0));  // frame
		if (off.x < 0.48 && off.y < 0.86) {
			c = vec3(0.03, 0.04, 0.07);
			if (luck > 0.58) {
				vec3 lamp = luck > 0.95 ? vec3(0.55, 0.2, 1.0) : (luck > 0.9 ? vec3(0.2, 0.8, 0.55) : vec3(1.0, 0.55, 0.2));
				light = lamp * (0.55 + 0.5 * speck(cell + 5.0)) * (0.7 + 0.3 * smoothstep(-0.9, 0.9, at.y));
				light *= 1.0 - 0.6 * step(0.3, off.x) * step(0.45, speck(cell + 9.0));  // curtains
			}
		}
		if (min(off.x, abs(at.y - 0.3)) < 0.045 && off.x < 0.48 && off.y < 0.86) {
			c = color * 0.8;
			light = vec3(0.0);
		}
	}
	ALBEDO = c;
	EMISSION = light;
	ROUGHNESS = 0.95;
}
