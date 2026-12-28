shader_type spatial;
// The steel of a very tall tower, lit from below. You see through it.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.35, 0.12);
uniform vec3 other : source_color = vec3(0.95, 0.85, 0.75);
uniform vec3 haze : source_color = vec3(0.2, 0.25, 0.43);
uniform float bands = 0.0;
uniform float cells = 3.0;

varying vec3 place;
varying float high;

void vertex() {
	place = VERTEX;
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float around = fract(UV.x * 4.0);
	float up = UV.y * 2.0 * cells;
	float f = fract(up);
	float beam = min(min(abs(around - f), abs(1.0 - around - f)), min(min(f, 1.0 - f), min(around, 1.0 - around) * 0.6));
	if (beam > 0.1) {
		discard;
	}
	vec3 c = mix(color, other, bands * step(0.5, fract(UV.y * 2.0 * 1.0 + 0.25)));
	ALBEDO = mix(c, haze, (1.0 - exp(-length(VERTEX) * 0.0025)));
}
