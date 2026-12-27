shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Something that should be dead: dark inside, lit along its edges, with a tail that sways.

uniform vec3 color : source_color = vec3(0.6, 0.2, 1.0);
uniform float sway = 0.0;
uniform float faded = 0.0;

void vertex() {
	float down = max(0.0, UV.y);
	VERTEX.x += sway * down * sin(VERTEX.y * 7.0 - TIME * 9.0);
	VERTEX.z += sway * 0.6 * down * cos(VERTEX.y * 5.0 - TIME * 7.0);
}

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = mix(color * 0.3, color * 1.5 + 0.12, smoothstep(0.25, 0.8, edge));
	// Fades by falling apart into dots, like everything else on this screen.
	if (fract(sin(dot(floor(FRAGCOORD.xy / 4.0), vec2(12.99, 78.23))) * 43758.5) < faded) {
		discard;
	}
}
