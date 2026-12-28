shader_type spatial;
// A carp: white, with the patches it is proud of. In Shibuya it is only light.
render_mode cull_disabled;
#include "grit.gdshaderinc"

uniform vec3 patch_color : source_color = vec3(0.95, 0.32, 0.06);
uniform float holo = 0.0;
instance uniform float luck = 0.0;

varying vec3 place;

void vertex() {
	place = VERTEX;
	VERTEX.x += 0.16 * sin(TIME * 5.0 + luck * 20.0 - VERTEX.z * 5.0) * smoothstep(-0.1, 0.5, VERTEX.z);
}

void fragment() {
	vec3 at = place * 2.4 + luck * 37.0;
	float blot = patches(at.xz + at.y * 0.4);
	vec3 c = mix(vec3(0.93, 0.9, 0.84), patch_color, step(0.5, blot));
	c = mix(c, vec3(0.05, 0.05, 0.07), step(0.8, patches(at.xz * 1.9 + 11.0)));
	vec2 scale = fract(vec2(place.x * 9.0 + step(0.5, fract(place.z * 4.5)) * 0.5, place.z * 9.0)) - 0.5;
	c *= 0.82 + 0.25 * step(length(scale), 0.42);
	if (holo > 0.5) {
		float line = step(0.3, fract(place.y * 14.0 - TIME * 0.8));
		if (fract(52.9829 * fract(dot(floor(FRAGCOORD.xy / 2.0), vec2(0.06711, 0.00584)))) > 0.55 + 0.35 * line) {
			discard;
		}
		ALBEDO = vec3(0.0);
		EMISSION = mix(vec3(0.15, 0.75, 1.0), patch_color, step(0.5, blot)) * (0.55 + 0.6 * line);
	} else {
		ALBEDO = c;
		EMISSION = c * 0.14;
	}
	ROUGHNESS = 0.35;
}
