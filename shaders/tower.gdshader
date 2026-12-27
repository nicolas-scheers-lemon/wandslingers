shader_type spatial;
// A tall building in Shibuya, in its own space so it may stand at any angle. Every one lights other windows.
#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.2, 0.2, 0.27);
uniform float bend = 0.0;  // 1 for a round tower
uniform vec2 room = vec2(1.5, 2.3);

varying vec3 place;
varying vec3 out_;
varying flat float luck;

void vertex() {
	vec3 big = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	place = VERTEX * big;
	out_ = NORMAL;
	luck = speck(floor(MODEL_MATRIX[3].xz * 3.0));
}

void fragment() {
	float around = bend > 0.5 ? atan(place.x, place.z) * 2.9 : (abs(out_.x) > abs(out_.z) ? place.z : place.x);
	vec2 wall = vec2(around, place.y) + luck * 40.0;
	vec2 cell = floor(wall / room);
	vec2 at = fract(wall / room);
	vec3 c = color * (0.55 + 0.6 * grime(wall * 0.7)) * (0.7 + 0.6 * luck);
	vec3 light = vec3(0.0);
	if (abs(out_.y) < 0.5) {
		float glass = step(0.1, at.x) * step(at.x, 0.9) * step(0.2, at.y) * step(at.y, 0.82);
		float chance = speck(cell + luck * 90.0);
		vec3 lamp = chance > 0.93 ? vec3(1.0, 0.25, 0.6) : (chance > 0.86 ? vec3(0.2, 0.85, 0.95) : (chance > 0.72 ? vec3(0.75, 0.85, 1.0) : vec3(1.0, 0.72, 0.38)));
		c = mix(c, vec3(0.03, 0.04, 0.07), glass);
		light = lamp * glass * step(0.52, chance) * (0.35 + 0.5 * speck(cell + 5.0)) * (0.7 + 0.3 * step(0.5, fract(at.x * 2.0)));
	}
	ALBEDO = c;
	EMISSION = light;
	ROUGHNESS = 0.9;
}
