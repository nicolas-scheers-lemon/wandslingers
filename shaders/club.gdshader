shader_type spatial;
render_mode unshaded, fog_disabled;
// Bare concrete and tall narrow windows, with a party behind them. In world space, and far off.
#include "grit.gdshaderinc"

uniform vec3 middle;
uniform float ground = 7.0;
uniform float light = 0.4;  // of the windows
uniform float many = 0.5;  // how many of them are lit
uniform float beat = 0.0;  // counts up, and picks which
uniform float heat = 0.0;  // 1 when it all goes off

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - middle;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 wall = abs(facing.x) > 0.5 ? place.zy : place.xy;
	wall.y -= ground;
	vec3 c = vec3(0.034, 0.026, 0.042) * (0.65 + 0.6 * grime(wall * 0.35));
	c *= 1.0 - 0.4 * step(abs(fract(wall.y / 4.0) - 0.5), 0.02);
	c += vec3(0.16, 0.07, 0.05) * exp(-max(wall.y, 0.0) * 0.4);  // lamps along the foot of it
	float column = floor(wall.x / 2.7 + 0.5);
	float off = abs(wall.x - column * 2.7);
	bool big = abs(place.x) < 13.0;
	float low = big ? 7.0 : 5.0;
	float high = big ? 21.5 : 11.0;
	if (facing.z > 0.5 && wall.y > low && wall.y < high && off < 0.95) {
		c *= 0.35;
		if (off < 0.68 && wall.y > low + 0.3 && wall.y < high - 0.3) {
			float storey = floor(wall.y / 2.4);
			float luck = speck(vec2(column, storey) + mod(beat, 64.0) * vec2(3.0, 7.0));
			vec3 lamp = mix(vec3(0.5, 0.28, 1.0), vec3(1.0, 0.92, 0.95), heat);
			lamp = mix(lamp, vec3(1.0, 0.06, 0.12), step(0.62, speck(vec2(column * 5.0, floor(beat / 4.0)))));
			c = vec3(0.03, 0.02, 0.05) + lamp * light * (0.12 + step(1.0 - many, luck));
			c *= 1.0 - 0.75 * max(step(off, 0.07), step(fract(wall.y / 2.4), 0.06));
		}
	}
	ALBEDO = c;
}
