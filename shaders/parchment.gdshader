shader_type canvas_item;
// A torn sheet in big pixels, for the few words that stay on the screen.
#include "grit.gdshaderinc"

uniform vec2 size = vec2(400.0);
const float DOT = 4.0;

varying vec2 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 dots = floor(size / DOT);
	vec2 at = floor(place / DOT);
	float rim = min(min(at.x, dots.x - 1.0 - at.x), min(at.y, dots.y - 1.0 - at.y));
	float bite = 3.0 * patches(at / 5.0) + 4.0 * smoothstep(0.6, 0.9, patches(at / 17.0));
	if (rim < bite) {
		discard;
	}
	float light = 0.75 + 0.35 * smoothstep(0.25, 0.7, grime(at / 28.0)) + 0.08 * (speck(at) - 0.5);
	light *= mix(0.45, 1.0, smoothstep(0.0, 9.0, rim - bite));
	light = floor(light * 7.0 + mod(at.x + at.y, 2.0) * 0.5) / 7.0;
	COLOR = vec4(mix(vec3(0.3, 0.17, 0.08), vec3(0.84, 0.7, 0.46), clamp(light, 0.0, 1.0)), 1.0);
}
