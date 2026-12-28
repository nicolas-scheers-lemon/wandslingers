shader_type spatial;
render_mode cull_disabled;
// Sand in big grains: ripples from the wind, dark where the sea has been, and the sea itself where it still is.

#include "shore.gdshaderinc"
#include "grit.gdshaderinc"

uniform float shore = -109.3;
uniform float foot = -103.4;  // of the cliffs
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (floor(at.xz / 0.08) + 0.5) * 0.08;
	float line = swash(p.x, shore, TIME);
	float dry = lumps(p * 0.45) * 0.6 + lumps(p * 1.4 + 9.0) * 0.4;
	vec3 c = mix(tint(0.86, 0.68, 0.46), tint(1.0, 0.86, 0.6), dry);
	// Ripples, where nobody has walked
	float wave = sin(p.y * 9.0 + 2.6 * lumps(p * vec2(0.5, 0.9)) + p.x * 0.7);
	c *= 1.0 - 0.2 * step(0.5, wave) * step(0.38, dry);
	c *= 0.93 + 0.14 * grain(p / 0.08);
	// Shells, ground small, and pebbles under the cliff
	float bit = speck(floor(p / 0.08));
	c = mix(c, tint(0.93, 0.88, 0.8), step(0.99, bit));
	c = mix(c, tint(0.45, 0.45, 0.47), step(bit, 0.08 * smoothstep(foot - 2.0, foot + 0.4, p.y) - 0.002));
	// A line of weed at the last high tide
	float tide = shore + 3.3 + 0.8 * sin(p.x * 0.35 + 0.4) + 0.5 * lumps(p * 0.8);
	c = mix(c, tint(0.2, 0.25, 0.17), step(abs(p.y - tide), 0.17) * step(0.5, lumps(p * vec2(1.2, 3.0) + 4.0)));
	// Wet
	float reach = shore + 1.35 + 1.2 * sin(p.x * 0.35 + 0.6 * sin(p.x * 0.11));
	float wet = step(p.y, reach + 0.35 * lumps(p * 2.0));
	c *= mix(1.0, 0.5, wet);
	ROUGHNESS = mix(1.0, 0.45, wet);
	SPECULAR = 0.3;
	ALBEDO = c;
	EMISSION = c * tint(0.4, 0.36, 0.33);  // it keeps a little of the day
	if (p.y < line) {
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		EMISSION = mix(shallows(p, line, TIME), tint(0.72, 0.8, 0.84), foam(p, line, TIME));
	}
}
