shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Curtains of light on the inside of a wide open cylinder.

uniform vec3 low : source_color = vec3(0.15, 1.0, 0.55);
uniform vec3 high : source_color = vec3(0.45, 0.25, 1.0);
uniform float shift = 0.0;

varying vec2 place;
varying float up;

void vertex() {
	place = VERTEX.xz;
	float round_ = atan(VERTEX.x, VERTEX.z);
	up = clamp(VERTEX.y / 26.0 + 0.5, 0.0, 1.0);
	VERTEX.xz *= 1.0 + 0.1 * sin(round_ * 7.0 + TIME * 0.12 + shift);
	VERTEX.y += 4.0 * sin(round_ * 3.0 + shift * 2.0 + TIME * 0.07);
}

void fragment() {
	float round_ = atan(place.x, place.y);  // here, or it would smear where the circle closes
	float rays = 0.55 + 0.45 * sin(round_ * 90.0 + 5.0 * sin(round_ * 9.0 + TIME * 0.25 + shift));
	float folds = smoothstep(-0.1, 0.9, sin(round_ * 4.0 + shift * 3.0 + TIME * 0.05));
	float fade = smoothstep(0.0, 0.12, up) * pow(1.0 - up, 1.6);
	ALBEDO = mix(low, high, smoothstep(0.1, 0.7, up)) * 0.6;
	ALPHA = rays * folds * fade;
}
