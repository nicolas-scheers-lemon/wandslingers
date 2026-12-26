shader_type spatial;
render_mode unshaded, cull_disabled;
// An old page, printed in pixels as big as those of the world around it:
// torn edges, stains, the ring of a mug and ink that has worn away.
#include "grit.gdshaderinc"

uniform sampler2D print : source_color, filter_nearest, repeat_disable;
uniform vec2 dots = vec2(245.0, 295.0);
uniform float seed = 0.0;
uniform float spine = 0.0;  // the side it is bound on, 0 = left

void fragment() {
	vec2 dot_at = floor(UV * dots);
	vec2 uv = (dot_at + 0.5) / dots;
	vec2 at = dot_at + seed * 311.0;
	float outer = abs(uv.x - spine) * dots.x;
	float rim = min(min(dot_at.y, dots.y - 1.0 - dot_at.y), dots.x - outer);
	float bite = 1.0 + 3.0 * patches(at / 8.0) + 9.0 * smoothstep(0.62, 0.9, patches(at / 42.0));
	if (rim < bite) {
		discard;
	}
	float stain = grime(at / 60.0);
	float blot = grime(at / 110.0 + 11.0);
	float light = 0.72 + 0.4 * smoothstep(0.25, 0.7, stain) - 0.4 * smoothstep(0.55, 0.78, blot);
	light += 0.1 * (speck(at) - 0.5) - 0.25 * step(0.992, speck(at + 71.0));
	vec2 mug = dots * vec2(0.25 + 0.5 * speck(vec2(seed, 13.0)), 0.2 + 0.6 * speck(vec2(seed, 29.0)));
	float ring = abs(length(dot_at - mug) - 28.0);
	light -= 0.16 * step(0.5, speck(vec2(seed, 51.0))) * step(ring, 1.0) * step(0.42, patches(at / 14.0));
	light *= mix(0.35, 1.0, smoothstep(0.0, 22.0, rim - bite + 9.0 * stain));
	light *= mix(0.45, 1.0, smoothstep(0.0, 24.0, outer));
	// Only a handful of shades, like everything else here
	vec2 odd = mod(dot_at, 2.0);
	float grain = (odd.x == odd.y ? odd.x * 0.25 : 0.5 + odd.x * 0.25);
	light = floor(light * 6.0 + grain) / 6.0;
	vec3 paper = mix(vec3(0.17, 0.07, 0.03), vec3(0.72, 0.52, 0.26), clamp(light, 0.0, 1.0));

	vec4 ink = texture(print, uv);
	if (ink.a > 0.45) {
		paper = mix(paper, ink.rgb / ink.a, 0.86 + 0.14 * step(0.3, patches(at / 9.0)));
	}
	// Each fold of the sheet catches the light in its own way
	vec3 flat_side = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	vec3 lamp = normalize((VIEW_MATRIX * vec4(0.55, 1.0, 0.25, 0.0)).xyz);
	ALBEDO = paper * (0.55 + 0.5 * abs(dot(flat_side, lamp)));
}
