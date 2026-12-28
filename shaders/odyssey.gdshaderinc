// Two endless walls of light that meet in the middle of what you see.
// Slow and soft on purpose: nothing here goes on and off faster than three times a second.

float spark(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec3 rainbow(float h) {
	vec3 c = 0.5 + 0.5 * cos(6.2832 * (h + vec3(0.0, 0.33, 0.67)));
	return c * c * vec3(1.25, 0.95, 1.35);
}

// p: 0 in the middle, 1 at the top. detail: 0 leaves only the broad strokes.
vec3 slit_scan(vec2 p, float t, float detail) {
	float d = abs(p.x) + 0.012;
	float side = p.x < 0.0 ? 0.0 : 40.0;
	float far = 0.55 / d + t * 1.7;  // how far down the wall
	float up = p.y / d;  // and how high up it
	vec3 c = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		// Columns of lit slats, each its own colour
		float u = far * (0.7 + 0.45 * n) + n * 17.3;
		float cell = floor(u);
		float f = u - cell;
		float seed = side + n * 9.0;
		float r = spark(vec2(cell, seed));
		float col = smoothstep(0.0, 0.22, f) * smoothstep(0.75 - 0.35 * r, 0.3, f);
		float row = up * (0.55 + 0.5 * n) + t * (r - 0.5) * 0.7;
		float band = floor(row);
		float lamp = spark(vec2(band + cell * 7.0, seed + 3.0));
		float edge = smoothstep(0.0, 0.18, fract(row)) * smoothstep(1.0, 0.82, fract(row));
		float slats = mix(0.7, 0.35 + 0.65 * smoothstep(0.25, 0.5, abs(fract(row * 7.0) - 0.5) * 1.6), detail * smoothstep(0.03, 0.16, d));
		c += rainbow(r * 0.6 + spark(vec2(band, seed)) * 0.35 + t * 0.05 + n * 0.21) * col * edge * slats * smoothstep(0.38, 0.75, lamp) * (1.35 - 0.3 * n);
		// and long streaks over them
		float lane = up * (2.6 + 2.0 * n) + 5.0 * n;
		float streak = spark(vec2(floor(lane), seed + 21.0));
		float dash = far * 0.35 + streak * 19.0;
		c += rainbow(streak + 0.1 * n) * smoothstep(0.72, 0.95, streak) * smoothstep(0.5, 0.1, abs(fract(lane) - 0.5)) * smoothstep(0.0, 0.5, fract(dash)) * smoothstep(1.0, 0.6, fract(dash)) * 1.3;
	}
	c *= smoothstep(0.015, 0.17, d);  // too far off to make out
	// Where the walls meet it is only light
	float mid = 0.05 / (d + 0.03);
	c += rainbow(p.y * 0.35 + t * 0.09) * mid * mid * 0.55 + vec3(1.0, 0.9, 0.95) * exp(-d * 26.0) * exp(-abs(p.y) * 1.5);
	return c;
}
