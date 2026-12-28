shader_type spatial;
// Tokyo as far as you can see. Thousands of these, so it does its own haze: the lights carry further than the walls.
render_mode unshaded, fog_disabled, shadows_disabled;
#include "grit.gdshaderinc"

uniform vec3 haze : source_color = vec3(0.2, 0.25, 0.43);
uniform vec3 wall : source_color = vec3(0.045, 0.05, 0.1);

varying vec3 place;
varying vec3 out_;
varying flat vec3 big;
varying flat float luck;
varying flat vec4 own;  // x: how old the neighbourhood is, y: how many are still up

void vertex() {
	big = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	place = VERTEX * big;
	out_ = NORMAL;
	luck = speck(MODEL_MATRIX[3].xz * 0.37);
	own = INSTANCE_CUSTOM;
}

void fragment() {
	float away = length(VERTEX);
	float side = abs(out_.x) > abs(out_.z) ? place.z : place.x;
	float wide = abs(out_.x) > abs(out_.z) ? big.z : big.x;
	float down = big.y * 0.5 - place.y;  // from the roof
	vec3 c = wall * (0.7 + 0.7 * luck);
	vec3 light = vec3(0.0);
	vec3 paint = 0.55 + 0.45 * cos(6.2832 * (luck * 7.0 + vec3(0.0, 0.33, 0.67)));
	paint = mix(paint, vec3(1.0, 0.25, 0.4), 0.35);
	if (abs(out_.y) < 0.5) {
		c *= abs(out_.x) > 0.5 ? 1.0 : 1.5;
		vec2 room = vec2(1.7 + luck, 2.9);
		vec2 wall_at = vec2(side + luck * 40.0, down);
		vec2 cell = floor(wall_at / room);
		vec2 at = fract(wall_at / room);
		vec2 grain = fwidth(wall_at / room);
		float glass = step(0.14, at.x) * step(at.x, 0.86) * step(0.25, at.y) * step(at.y, 0.8);
		float floor_up = step(0.86, speck(vec2(cell.y, luck * 50.0)));  // a whole storey working late
		float lit = max(step(1.0 - own.y, speck(cell + luck * 90.0)), floor_up * (1.0 - own.x));
		float tone = speck(cell * 1.7 + luck * 31.0);
		vec3 lamp = tone > 0.75 ? vec3(0.65, 0.85, 1.0) : vec3(1.0, 0.74, 0.4);
		lamp = mix(lamp, tone > 0.94 ? vec3(1.0, 0.3, 0.7) : lamp, 1.0 - own.x);
		lamp = mix(lamp, vec3(1.0, 0.6, 0.25), own.x * 0.8);
		// where a window is smaller than a pixel only its glow is left
		float blur = smoothstep(0.45, 1.3, max(grain.x, grain.y));
		light = mix(lamp * glass * lit * (0.45 + 0.5 * speck(cell + 5.0)), vec3(1.0, 0.75, 0.52) * own.y * 0.3, blur);
		// a sign down the front, or a line of light round the top
		if (luck > 0.62 && own.x < 0.5) {
			float sign_ = step(abs(side - wide * 0.3), 0.75) * step(2.0, down) * step(down, 13.0);
			light = mix(light, paint * (0.75 + 0.35 * step(0.35, fract(down * 0.42))), sign_);
		}
		if (luck < 0.2) {
			light += paint * 0.9 * step(down, 0.55);
		}
	} else {
		// roofs: tanks and coolers, and a rim that catches the light from below
		vec2 roof = place.xz;
		vec2 half_ = big.xz * 0.5 - abs(roof);
		c = wall * (1.5 + 0.8 * speck(floor(roof / 1.6) + luck * 20.0));
		light = paint * 0.35 * step(min(half_.x, half_.y), 0.3) * step(luck, 0.5);
	}
	float thick = 1.0 - exp(-away * 0.005);
	float carry = 1.0 - exp(-away * 0.0036);
	// it sinks into the glow of its own streets
	float low = smoothstep(14.0, 52.0, down) * step(abs(out_.y), 0.5);
	c = mix(c, haze * 0.75, low * 0.8);
	ALBEDO = mix(c, haze, thick) + light * (1.0 - low * 0.75) * (1.0 - carry);
}
