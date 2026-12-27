shader_type spatial;
// A sushi belt made of light. You see the city through it, it stutters, and it holds plates but nobody's feet.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;


instance uniform vec4 glow : source_color = vec4(1.0, 0.3, 0.2, 1.0);

varying vec3 place;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	vec3 big = vec3(length(MODEL_MATRIX[0].xyz), 1.0, length(MODEL_MATRIX[2].xyz));
	place = VERTEX * big;
}

void fragment() {
	float wide = length(vec3(MODEL_MATRIX[0].xyz)) * 0.5;
	float r = length(place.xz);
	float turn = atan(place.x, place.z) / 6.2832 + 0.5;
	float mid = wide - 1.3;
	float bar = turn * 18.0;
	float slat = smoothstep(0.42, 0.36, abs(fract(bar) - 0.5)) * step(abs(r - mid), 1.05);
	float line = smoothstep(0.1, 0.04, abs(r - wide + 0.12)) + smoothstep(0.07, 0.03, abs(r - mid + 1.15));
	// parts of it drop out for a moment, now here and now there
	float tick = floor(TIME * 2.4);
	float lost = step(0.72, hash(floor(bar) * 3.1 + tick * 7.7));
	float scan = 0.55 + 0.45 * step(0.5, fract(r * 3.5 - TIME * 0.8));
	float breath = 0.85 + 0.15 * sin(TIME * 5.0);
	ALBEDO = glow.rgb * (0.8 + 0.7 * line);
	ALPHA = clamp(slat * scan * (lost > 0.5 ? 0.04 : 0.3) + line * (lost > 0.5 ? 0.25 : 0.85), 0.0, 1.0) * breath;
}
