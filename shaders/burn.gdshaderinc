#include "grit.gdshaderinc"
// Clothes char from the hem up as a mage gets hurt. Everything below burn_line, a height in the world, is gone.
uniform float burn_line = -1000.0;

// How far over the line this spot is, in metres; less than 0 is untouched.
float charred(float height, vec3 spot) {
	vec2 at = vec2(atan(spot.x, spot.z + 0.001) * 3.0, spot.y * 9.0);
	return burn_line - height + 0.13 * (patches(at * 1.7) - 0.5);
}

// Embers along the edge, wider from afar so you can still see it, and a few cracks below.
vec3 embers(float over, vec3 spot, float distance_, float now) {
	float wide = 0.05 + distance_ * 0.007;
	float edge = 1.0 - smoothstep(0.0, wide, over);
	vec2 at = vec2(atan(spot.x, spot.z + 0.001) * 6.0, spot.y * 20.0);
	float cracks = smoothstep(0.72, 0.85, patches(at + vec2(0.0, now * 0.4))) * exp(-over * 3.0);
	float flicker = 0.8 + 0.2 * sin(now * 9.0 + spot.y * 20.0 + spot.x * 14.0);
	return vec3(1.0, 0.3, 0.04) * (edge * 2.6 + cracks * 1.1) * flicker;
}
