shader_type spatial;
render_mode cull_disabled;
// A lotus leaf. Under your weight it goes from green to brown, and light shows through where it tears.
#include "grit.gdshaderinc"

instance uniform float worn = 0.0;
varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float out_ = length(place.xz) * 2.0;
	float turn = atan(place.x, place.z);
	float vein = step(0.93, abs(cos(turn * 4.5))) * step(out_, 0.94) + step(0.94, out_) * 0.6;
	vec3 fresh = mix(vec3(0.012, 0.075, 0.025), vec3(0.03, 0.13, 0.035), patches(place.xz * 13.0));
	vec3 dead = mix(vec3(0.2, 0.06, 0.01), vec3(0.07, 0.02, 0.01), patches(place.xz * 17.0));
	float rot = clamp(worn * 2.2 - 0.25 + (patches(place.xz * 9.0) - 0.5) * 0.7, 0.0, 1.0);
	float tear = 1.0 - smoothstep(0.0, 0.03 + 0.09 * worn, abs(patches(place.xz * 7.0 + 3.0) - 0.5));
	vec3 skin = mix(mix(fresh, dead, rot), vec3(0.08, 0.24, 0.06) * (1.0 - 0.6 * rot), vein * 0.6);
	ALBEDO = skin;
	ROUGHNESS = 0.6;
	EMISSION = vec3(0.004, 0.025, 0.01) * (1.0 - rot) + vec3(1.0, 0.42, 0.06) * tear * smoothstep(0.15, 0.5, worn) * 1.6;
}
