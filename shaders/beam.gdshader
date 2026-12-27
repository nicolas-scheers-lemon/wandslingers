shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// A shaft of light that thins out towards the top and the sides.

uniform vec3 color : source_color = vec3(0.35, 0.75, 1.0);
uniform float strength = 0.3;
uniform float tall = 7.5;

varying float up;

void vertex() {
	up = VERTEX.y / tall + 0.5;
}

void fragment() {
	float rim = pow(abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = color;
	ALPHA = strength * rim * pow(1.0 - clamp(up, 0.0, 1.0), 1.4) * (0.9 + 0.1 * sin(TIME * 1.7 + up * 9.0));
}
