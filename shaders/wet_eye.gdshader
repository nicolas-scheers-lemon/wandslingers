shader_type spatial;
// An eye that sees the end of everything, with all of it in there.
#include "odyssey.gdshaderinc"

uniform vec3 color : source_color = vec3(0.02);
uniform float time = 0.0;
uniform float shine = 1.0;

void fragment() {
	vec2 p = NORMAL.xy * 1.9 * vec2(-1.0, 1.0);
	ALBEDO = color;
	ROUGHNESS = 0.12;
	EMISSION = pow(min(slit_scan(p, time, 0.0), vec3(1.4)), vec3(2.2)) * shine * smoothstep(0.1, 0.45, NORMAL.z);
}
