shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// A stripe of a zebra crossing made of light. "gone" goes from 0, solid, over 1, about to go out, to 2: just an outline.
#include "grit.gdshaderinc"

instance uniform float gone = 0.0;
varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 at = abs(place.xz) * 2.0;
	float rim = step(1.0 - 0.03, at.x) + step(1.0 - 0.13, at.y);
	float warn = clamp(gone * 5.0, 0.0, 1.0);
	float bits = speck(floor(vec2(place.x * 54.0, place.z * 12.0)) + floor(TIME * 3.0));
	float beat = 0.5 + 0.5 * sin(TIME * 12.0);
	vec3 color = mix(vec3(0.85, 0.92, 1.0), mix(vec3(1.0, 0.12, 0.02), vec3(1.0, 0.4, 0.04), beat), warn);
	if (gone > 1.5) {
		ALBEDO = vec3(1.0, 0.25, 0.2);
		ALPHA = min(rim, 1.0) * 0.4;
	} else {
		ALBEDO = color * (1.0 + min(rim, 1.0) * 0.5);
		ALPHA = warn > 0.0 ? step(gone * 0.75, bits + 0.25) * 0.95 : 0.97;
	}
}
