shader_type spatial;
render_mode cull_disabled;
// Cloth with a zigzag hem and scattered diamonds, drawn from mesh position (no textures).
#include "burn.gdshaderinc"
uniform float tatters = 1.0;
uniform vec4 cloth : source_color;
uniform vec4 trim : source_color;
uniform float hem_y;
uniform bool patched = true;
uniform float band;
uniform int motif = 0; // see the list in outfits.gd
// Robe movement: the hem drifts by sway, ripples by flap and spreads by puff.
uniform vec2 sway = vec2(0.0);
uniform float flap = 0.0;
uniform float puff = 0.0;
// Where the loose cloth starts, how long it is, and a wave running down it (capes).
uniform float loose_top = 0.31;
uniform float loose_length = 0.62;
uniform float wave = 0.0;
varying vec3 pos;
varying float above;

void vertex() {
	pos = VERTEX;
	float loose = clamp((loose_top - VERTEX.y) / loose_length, 0.0, 1.0);
	loose *= loose;
	float angle = atan(VERTEX.x, VERTEX.z);
	float ripple = sin(angle * 5.0 + TIME * 11.0) * flap + puff;
	ripple += sin(TIME * 9.0 + VERTEX.y * 8.0 + VERTEX.x * 3.0) * wave;
	VERTEX.xz += (sway + normalize(VERTEX.xz + vec2(0.0001)) * ripple) * loose;
	above = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float around = atan(pos.x, pos.z) / TAU;
	float up = pos.y - hem_y;
	float zigzag = abs(fract(around * 14.0) - 0.5) * 2.0;
	float t = (up + 0.0) / max(band, 0.001);
	float pattern = 0.0;
	float star = 0.0;
	if (band > 0.0 && t < 1.25) {
		pattern = (t < 0.22 || (t > 0.4 + zigzag * 0.35 && t < 0.65 + zigzag * 0.35) || t > 1.1) ? 1.0 : 0.0;
	} else {
		vec2 cell = vec2(around * 7.0, pos.y * 7.0);
		if (motif == 1) { // stars, each at its own spot and size
			cell *= 1.7;
			vec2 id = floor(cell);
			float dice = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
			vec2 d = abs(fract(cell) - 0.3 - 0.4 * vec2(dice, fract(dice * 7.3)));
			star = step(d.x + d.y + 6.0 * d.x * d.y, 0.06 + 0.16 * fract(dice * 3.7)) * step(0.35, dice);
			pattern = star;
		} else if (motif == 2) {
			pattern = step(0.5, fract(around * 16.0));
		} else if (motif == 3) { // rows of leaves or feathers
			cell = vec2(around * 13.0, pos.y * 9.0);
			cell.x += mod(floor(cell.y), 2.0) * 0.5;
			vec2 f = fract(cell);
			pattern = step(0.42, abs(f.x - 0.5) + (1.0 - f.y) * 0.45 - 0.05);
		} else if (motif == 5) { // flames licking up from the hem
			float height = 0.24 + 0.13 * sin(around * 60.0 + TIME * 2.0) + 0.08 * sin(around * 137.0 - TIME * 3.3);
			pattern = step(up, height);
			star = pattern * step(up, height * 0.6) * 0.6;
		} else if (motif == 0) {
			cell.x += mod(floor(cell.y), 2.0) * 0.5;
			vec2 d = abs(fract(cell) - 0.5);
			pattern = step(d.x * 1.3 + d.y, 0.16);
		}
	}
	// Worn thin: faded, blotched and dusty, darker and in shreds towards the hem.
	vec2 at = vec2(around * 11.0, pos.y * 9.0);
	float dirt = grime(at + 3.0);
	if (band > 0.0 && up < min(band, 0.075) * (0.75 * pow(patches(vec2(around * 46.0, 2.0)), 2.0) + 0.5 * smoothstep(0.6, 0.9, patches(vec2(around * 15.0, 9.0))))) {
		discard;
	}
	pattern *= 1.0 - 0.45 * smoothstep(0.5, 0.68, grime(at * 1.4 + 21.0));  // the print has rubbed off
	vec3 c = mix(cloth.rgb, trim.rgb, pattern);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(1.1, 0.95, 0.74), 0.28);
	c *= mix(0.62, 0.94, smoothstep(0.28, 0.66, dirt));
	c *= 0.84 + 0.32 * patches(vec2(around * 90.0, pos.y * 14.0));  // threads
	// Patches sewn on, with big stitches.
	vec2 sheet = vec2(around * 5.0 + 0.35, pos.y * 4.2 + 0.2);
	float which = speck(floor(sheet) + 4.0);
	vec2 off = abs(fract(sheet) - 0.5 - 0.12 * (vec2(which, fract(which * 9.0)) - 0.5));
	float side = max(off.x, off.y);
	if (patched && which > 0.8 && side < 0.27) {
		c = mix(trim.rgb, vec3(0.4, 0.31, 0.2), 0.65) * (0.65 + 0.5 * dirt);
		if (side > 0.215 && fract((off.x + off.y) * 9.0) > 0.45) {
			c = vec3(0.6, 0.5, 0.34);
		}
	}
	float low = band > 0.0 ? 1.0 - smoothstep(0.0, band * 3.2, up + 0.12 * (dirt - 0.5)) : 0.0;
	c = mix(c, vec3(0.33, 0.25, 0.16) * (0.4 + 0.7 * dirt), 0.42 * low);
	ALBEDO = c * vec3(0.92, 0.83, 0.7);
	EMISSION = trim.rgb * star * 0.9;
	ROUGHNESS = 0.95;
	float over = charred(above, pos);
	if (over > 0.0) {
		// In tatters, more so the longer ago it burned
		if (patches(vec2(around * 34.0, pos.y * 13.0)) > 1.08 - 0.5 * tatters * smoothstep(0.03, 0.7, over)) {
			discard;
		}
		ALBEDO = vec3(0.03, 0.022, 0.026);
		EMISSION = embers(over, pos, -VERTEX.z, TIME);
	}
}
