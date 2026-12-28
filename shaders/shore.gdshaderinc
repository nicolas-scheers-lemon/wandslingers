// The water's edge, shared by the sea and the sand so the one runs up over the other.

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453);
}

float lumps(vec2 p) {
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(grain(p), grain(p + vec2(1.0, 0.0)), f.x), mix(grain(p + vec2(0.0, 1.0)), grain(p + 1.0), f.x), f.y);
}

vec3 tint(float r, float g, float b) {  // colours as we write them everywhere else
	return pow(vec3(r, g, b), vec3(2.2));
}

// How far up the sand the water comes, here and now
float swash(float x, float shore, float time) {
	return shore + 1.2 * sin(x * 0.35 + 0.6 * sin(x * 0.11)) + 1.1 * sin(time * 0.6);
}

// Foam: a lip at the very edge, lace behind it, and lines further out
float foam(vec2 p, float line, float time) {
	float behind = line - p.y;
	float thick = 0.14 + 0.2 * lumps(p * vec2(1.3, 0.6) + time * 0.2);
	float out_ = step(0.0, behind) * step(behind, thick);
	float lace = abs(lumps(p * 1.5 + vec2(0.0, time * 0.25)) - 0.5);
	out_ = max(out_, step(0.0, behind) * step(lace, 0.07 * (1.0 - behind / 1.9)) * 0.7);
	for (int i = 1; i < 3; i++) {
		float z = line - float(i) * 2.6 + 0.9 * fract(time * 0.12 + float(i) * 0.33);
		float ridge = 1.0 - smoothstep(0.0, 0.34 - 0.07 * float(i), abs(p.y - z));
		out_ = max(out_, step(0.45, ridge * (0.3 + lumps(p * 1.7 + time * 0.1))));
	}
	return out_;
}

// Thin water over sand, with something in it that lights up where it is stirred
vec3 shallows(vec2 p, float line, float time) {
	float behind = line - p.y;
	vec3 c = mix(tint(0.2, 0.42, 0.44), tint(0.11, 0.34, 0.41), smoothstep(0.0, 5.0, behind));
	c *= 0.88 + 0.24 * step(0.55, lumps(p * vec2(0.8, 2.0) + time * 0.4));
	float stir = step(0.985, grain(p / 0.16 + floor(time * 2.0 + 5.0 * grain(p / 0.16)))) * smoothstep(7.0, 1.0, behind);
	return mix(c, tint(0.3, 0.95, 0.9), stir);
}
