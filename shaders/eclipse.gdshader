shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// What is left of the sun while something stands in front of it.

uniform vec3 color : source_color = vec3(1.0, 0.62, 0.25);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rays = 0.6 + 0.22 * sin(a * 7.0 + TIME * 0.13) + 0.18 * sin(a * 17.0 - TIME * 0.21);
	float rim = smoothstep(0.375, 0.39, r) * exp(-max(0.0, r - 0.39) * 42.0) * 2.4;
	float glow = smoothstep(0.37, 0.4, r) * exp(-max(0.0, r - 0.39) * (12.0 - 4.0 * rays)) * 0.75;
	ALBEDO = (mix(color, vec3(1.0, 0.95, 0.85), clamp(rim, 0.0, 1.0)) * rim + color * glow) * smoothstep(1.0, 0.75, r);
}
