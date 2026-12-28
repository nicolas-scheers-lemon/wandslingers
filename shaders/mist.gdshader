shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The sea of mist under the Monkey Road.
#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.4, 0.45, 0.6);
uniform float thick = 0.6;
uniform vec2 drift = vec2(0.3, 0.1);

varying vec3 place;
varying vec3 mid;

void vertex() {
	mid = MODEL_MATRIX[3].xyz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = place.xz * 0.07 + drift * TIME * 0.12;
	float puff = patches(at) * 0.6 + patches(at * 2.3 - drift * TIME * 0.1) * 0.3 + patches(at * 5.1) * 0.1;
	ALBEDO = color * (0.75 + 0.5 * puff);
	ALPHA = clamp(smoothstep(0.5 - thick * 0.5, 1.1 - thick * 0.5, puff + thick * 0.35), 0.0, 1.0) * (1.0 - smoothstep(60.0, 190.0, distance(place.xz, mid.xz)));  // and further out there is the city
}
