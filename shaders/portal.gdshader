shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A turning whirlpool of light on a disc.

uniform vec3 color : source_color = vec3(0.6, 0.4, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x);
	float arms = 0.5 + 0.5 * sin(a * 3.0 + 7.0 / (r + 0.35) + TIME * 2.2);
	float fine = 0.5 + 0.5 * sin(a * 5.0 - r * 14.0 + TIME * 3.1);
	float light = 0.12 + 0.75 * arms * arms + 0.25 * fine;
	light = mix(light, 1.7, smoothstep(0.35, 0.0, r)) + smoothstep(0.82, 1.0, r);
	ALBEDO = color * light * 1.3;
}
