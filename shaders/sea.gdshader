shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// The sea at night, in big pixels: a swell, the moon's road across it, and foam where it meets the sand.

uniform vec2 moon = vec2(-0.4, -0.917);  // which way it stands
uniform float shore = -109.3;
varying vec3 at;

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

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = smoothstep(shore, shore - 30.0, w.z);
	VERTEX.y += (0.06 + 0.3 * far) * (sin(w.x * 0.21 + TIME * 0.8) * 0.5 + sin(w.z * 0.33 + w.x * 0.08 + TIME * 1.1) * 0.5) - 0.12 * far;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 to = at.xz - CAMERA_POSITION_WORLD.xz;
	float away = length(to);
	float size = 0.16 * max(1.0, floor(away / 22.0) + 1.0);  // the pixels grow with the distance
	vec2 p = floor(at.xz / size) * size;
	float swell = lumps(p * vec2(0.35, 0.8) + vec2(TIME * 0.35, TIME * 0.5)) * 0.6 + lumps(p * vec2(1.1, 2.3) - vec2(TIME * 0.5, TIME * 0.8)) * 0.4;
	vec3 deep = mix(tint(0.05, 0.11, 0.2), tint(0.08, 0.17, 0.28), step(0.52, swell));
	deep = mix(deep, tint(0.14, 0.27, 0.38), step(0.72, swell));
	// Shallow and green near the sand
	deep += tint(0.06, 0.2, 0.23) * smoothstep(shore - 16.0, shore, p.y);
	// The road to the moon
	float off = abs(to.x * moon.y - to.y * moon.x) / max(away, 1.0);
	float facing = step(0.0, dot(to, moon));
	float road = facing * (1.0 - smoothstep(0.03, 0.2 + 3.0 / (away + 8.0), off));
	road *= 0.35 + 0.65 * smoothstep(5.0, 20.0, away);
	float spark = step(1.02 - 0.5 * road, swell + 0.12 * grain(p * 3.0 + floor(TIME * 4.0)));
	deep = mix(deep, vec3(0.95, 0.88, 0.68), spark * road * 0.85);
	// Foam comes and goes
	float line = shore + 1.2 * sin(p.x * 0.35 + 0.6 * sin(p.x * 0.11)) + 1.1 * sin(TIME * 0.6);
	for (int i = 0; i < 3; i++) {
		float z = line - float(i) * 2.6 - 0.9 * fract(TIME * 0.12 + float(i) * 0.33) * -1.0;
		float foam = 1.0 - smoothstep(0.0, 0.34 - 0.07 * float(i), abs(p.y - z));
		deep = mix(deep, tint(0.68, 0.76, 0.82), step(0.35, foam * (0.55 + 0.75 * lumps(p * 1.7))));
	}
	// Into the sky, a long way off
	ALBEDO = mix(deep, tint(0.055, 0.075, 0.17), smoothstep(60.0, 260.0, away));
}
