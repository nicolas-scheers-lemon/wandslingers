shader_type spatial;
render_mode unshaded, cull_disabled;
// Glass with the moon behind it. See rose_window.gd, which paints it.

uniform sampler2D glass : source_color, filter_nearest;
uniform int chosen = 0;

void fragment() {
	vec4 pane = texture(glass, UV);
	if (pane.a < 0.5) {
		discard;
	}
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float turn = 6.2831853 * float(chosen) / 6.0;
	float near = 1.0 - smoothstep(0.24, 0.30, distance(p, vec2(sin(turn), cos(turn)) * 0.62));
	float moon = 1.0 - smoothstep(0.2, 1.0, distance(p, vec2(0.0, 0.1)));
	// Old glass is never even, and clouds pass now and then
	vec2 lump = floor(UV * 160.0) / 160.0;
	float uneven = 0.86 + 0.14 * sin(lump.x * 41.0 + 3.0 * sin(lump.y * 23.0));
	float cloud = 0.9 + 0.1 * sin(TIME * 0.35 + lump.x * 3.0);
	float shine = (0.6 + 0.5 * moon) * uneven * cloud;
	shine = mix(shine, 3.0 + 0.2 * sin(TIME * 1.3), near);
	ALBEDO = pane.rgb * shine + vec3(0.012, 0.01, 0.02);
}
