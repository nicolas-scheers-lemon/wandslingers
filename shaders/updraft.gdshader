shader_type spatial;
// Hot air on its way up. You see it by what it takes along.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.85, 0.92, 1.0);
uniform float tall = 20.0;
instance uniform float blows = 1.0;

varying vec3 place;

void vertex() {
	place = VERTEX;
	float up = VERTEX.y + tall * 0.5;
	VERTEX.xz *= 0.85 + 0.12 * sin(up * 1.1 - TIME * 4.0) + 0.25 * smoothstep(tall - 2.5, tall, up);
}

void fragment() {
	float up = place.y + tall * 0.5;
	float turn = atan(place.x, place.z) / 6.2832 * 14.0;
	float rise = up * 0.55 - TIME * (blows > 0.75 ? 5.5 : 2.2);
	float puff = patches(vec2(turn + up * 0.35, rise)) * 0.65 + patches(vec2(turn * 2.0, rise * 2.1)) * 0.35;
	float streak = step(0.93, patches(vec2(turn * 3.0 + up * 0.35, rise * 0.45)));
	float ends = smoothstep(0.0, 6.0, up) * smoothstep(tall, tall - 3.0, up);
	ALBEDO = color * (0.8 + 0.5 * puff);
	ALPHA = clamp((smoothstep(0.42, 0.95, puff) * 0.5 + streak * 0.6) * ends * smoothstep(0.0, 0.6, blows), 0.0, 0.85);
}
