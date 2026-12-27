shader_type spatial;
render_mode unshaded;
// A video wall. Slow on purpose: nothing here blinks.

uniform float channel = 0.0;

float disc(vec2 p, vec2 at, vec2 size) {
	return step(length((p - at) / size), 1.0);
}

void fragment() {
	vec2 dots = vec2(56.0, 34.0);
	vec2 p = (floor(UV * dots) + 0.5) / dots * 2.0 - 1.0;
	p.y = -p.y;
	float t = TIME * 0.5 + channel * 3.0;
	vec3 one = 0.5 + 0.5 * cos(channel * 2.4 + vec3(0.0, 2.1, 4.2));
	vec3 other = 0.5 + 0.5 * cos(channel * 2.4 + 2.5 + vec3(0.0, 2.1, 4.2));
	vec3 c = mix(one, other, 0.5 + 0.5 * sin(p.x * 2.0 + p.y * 3.0 + t)) * 0.55;
	float turn = atan(p.y, p.x);
	c = mix(c, c * 1.7, step(0.0, sin(turn * 12.0 + t * 0.7)));  // rays
	// A monkey, who is famous here
	vec2 m = p - vec2(0.08 * sin(t * 1.3), 0.05 * sin(t * 2.0));
	c = mix(c, vec3(0.42, 0.33, 0.25), max(disc(m, vec2(0.0), vec2(0.52, 0.72)), max(disc(m, vec2(-0.5, 0.05), vec2(0.14, 0.24)), disc(m, vec2(0.5, 0.05), vec2(0.14, 0.24)))));
	c = mix(c, vec3(0.95, 0.42, 0.34), max(disc(m, vec2(0.0, -0.18), vec2(0.36, 0.42)), max(disc(m, vec2(-0.16, 0.18), vec2(0.2, 0.26)), disc(m, vec2(0.16, 0.18), vec2(0.2, 0.26)))));
	float wink = step(0.93, sin(t * 0.8));
	c = mix(c, vec3(0.05), max(disc(m, vec2(-0.16, 0.12), vec2(0.06, 0.11)), disc(m, vec2(0.16, 0.12), vec2(0.06, mix(0.11, 0.02, wink)))));
	c = mix(c, vec3(0.3, 0.05, 0.05), step(abs(m.y + 0.36 - m.x * m.x * 0.9), 0.035) * step(abs(m.x), 0.2));
	vec2 grid = abs(fract(UV * dots) - 0.5);
	c *= 0.65 + 0.35 * step(max(grid.x, grid.y), 0.38);
	ALBEDO = c * 1.25;
}
