shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Water on its way up: streaks and gaps, whiter at the top.

#include "grit.gdshaderinc"

uniform float fade = 0.0;

void fragment() {
	float around = floor(UV.x * 18.0) / 18.0;
	float up = 1.0 - UV.y;
	float streak = patches(vec2(around * 18.0, floor((up * 7.0 - TIME * 9.0) * 4.0) / 4.0));
	if (streak < 0.42 + 0.3 * up + fade) {
		discard;
	}
	ALBEDO = mix(vec3(0.09, 0.42, 0.45), vec3(0.62, 0.78, 0.82), step(0.68, streak + 0.25 * up));
}
