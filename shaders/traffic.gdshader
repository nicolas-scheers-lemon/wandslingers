shader_type spatial;
// An expressway seen from far away: white lights coming, red ones going.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "grit.gdshaderinc"

uniform vec3 haze : source_color = vec3(0.2, 0.25, 0.43);

void fragment() {
	float away = length(VERTEX);
	float lane = floor(UV.x * 6.0);
	float across = fract(UV.x * 6.0);
	bool coming = lane < 3.0;
	float pace = (9.0 + 4.0 * speck(vec2(lane, 3.0))) * (coming ? 1.0 : -1.0);
	float along = (UV.y + TIME * pace) / 9.0;
	float there = step(0.45, speck(vec2(floor(along), lane)));
	float dot_ = there * step(abs(fract(along) - 0.5), coming ? 0.13 : 0.08) * step(abs(across - 0.5), 0.27);
	vec3 c = vec3(0.07, 0.07, 0.1);
	c = mix(c, vec3(1.0, 0.7, 0.35) * 0.8, step(UV.x, 0.03) + step(0.97, UV.x));
	c = mix(c, haze, 1.0 - exp(-away * 0.005));
	ALBEDO = c + (coming ? vec3(1.0, 0.95, 0.8) : vec3(1.0, 0.12, 0.08)) * dot_ * exp(-away * 0.003);
}
