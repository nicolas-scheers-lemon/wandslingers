shader_type canvas_item;
// Carried off by the altar, on the way to a friend.
void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0) * 2.0;
	float r = length(p) + 0.02;
	float a = atan(p.y, p.x);
	float arms = 0.5 + 0.5 * sin(a * 4.0 + 3.0 / r + TIME * 3.0);
	float rings = 0.5 + 0.5 * sin(5.0 / r + TIME * 6.0);
	vec3 c = mix(vec3(0.07, 0.03, 0.16), vec3(0.2, 0.85, 0.75), arms * arms * 0.75 + rings * 0.2);
	COLOR = vec4(c * smoothstep(0.0, 0.7, r) * 0.9, 1.0);
}
