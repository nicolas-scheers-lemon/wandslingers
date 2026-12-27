shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// A beam across the night sky, which thins out as it goes.

uniform vec3 color : source_color = vec3(0.75, 0.6, 1.0);
uniform float strength = 0.2;

varying float up;

void vertex() {
	up = VERTEX.y / 60.0 + 0.5;
}

void fragment() {
	ALBEDO = color;
	ALPHA = strength * pow(abs(dot(NORMAL, VIEW)), 1.5) * pow(1.0 - clamp(up, 0.0, 1.0), 1.2);
}
