shader_type canvas_item;
// On the way from one world to another: the walls of light, and you in front of them. See voyage.gd.
#include "odyssey.gdshaderinc"

uniform sampler2D face : filter_linear;
uniform float time = 0.0;
uniform float seated = 0.0;  // 1 once you are in front of it
uniform float opening = 0.0;  // the new world comes out of the middle

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0) * 2.0;
	vec3 c = slit_scan(p, time, 1.0);
	// The light slides over the glass between you and it
	vec4 you = texture(face, SCREEN_UV);
	you.rgb = you.rgb * you.rgb * (1.9 - 0.9 * you.rgb) + slit_scan(p * 0.55 + vec2(0.16, -0.1), time, 0.0) * 0.08;  // darker shadows
	c = mix(c, you.rgb, you.a * seated);
	c = c / (0.75 + 0.4 * c);
	float side = abs(p.x);
	float gone = opening * 2.4;
	c += vec3(1.0, 0.85, 0.95) * smoothstep(0.35, 0.0, side - gone) * smoothstep(0.0, 0.15, opening);
	COLOR = vec4(c, smoothstep(gone - 0.12, gone, side + step(opening, 0.0)));
}
