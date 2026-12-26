shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Light spiralling into a black hole, on a disc with a gap in the middle.

uniform vec3 color : source_color = vec3(0.6, 0.3, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float arms = 0.5 + 0.5 * sin(a * 4.0 + 9.0 / (r + 0.2) + TIME * 9.0);
	float fine = 0.5 + 0.5 * sin(a * 7.0 + r * 22.0 + TIME * 13.0);
	float light = arms * 0.8 + fine * 0.35;
	if (r > 1.0 || r < 0.36 || light < 0.25 + 0.9 * smoothstep(0.5, 1.0, r)) {
		discard;
	}
	ALBEDO = mix(vec3(1.0, 0.85, 0.6), color, smoothstep(0.36, 0.7, r)) * (0.6 + light);
}
