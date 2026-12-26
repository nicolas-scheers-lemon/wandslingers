// Soft random patches and grain, for things that have seen some use.
float speck(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float patches(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(speck(cell), speck(cell + vec2(1, 0)), f.x), mix(speck(cell + vec2(0, 1)), speck(cell + vec2(1, 1)), f.x), f.y);
}

float grime(vec2 p) {
	return patches(p) * 0.5 + patches(p * 2.1 + 7.0) * 0.27 + patches(p * 4.3 + 3.0) * 0.15 + patches(p * 8.7) * 0.08;
}
