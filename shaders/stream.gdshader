shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Water that is only half in this world. UV.x goes across, UV.y along it in metres; COLOR.a fades out the ends.
#include "grit.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.05, 0.3, 0.45);
uniform vec3 foam : source_color = vec3(0.6, 0.95, 1.0);
uniform float wide = 5.0;
uniform float speed = 1.5;

void vertex() {
	VERTEX.y += 0.05 * sin(UV.y * 1.7 + TIME * 1.9) + 0.03 * sin(UV.x * 7.0 + TIME * 2.6);
}

void fragment() {
	vec2 at = (floor(vec2((UV.x - 0.5) * wide, UV.y) * 9.0) + 0.5) / 9.0;
	float flow = at.y - TIME * speed;
	float slow = patches(vec2(at.x * 1.1, flow * 0.35));
	float lines = patches(vec2(at.x * 4.5 + slow * 2.0, flow * 0.55));
	float edge = 1.0 - abs(at.x) / (wide * 0.5);
	float shore = edge + (patches(vec2(at.x * 1.5, flow * 0.8)) - 0.5) * 0.3;
	float white = step(0.76, lines) + step(0.02, shore) * step(shore, 0.12);
	float spark = step(0.985, speck(floor(vec2(at.x * 9.0, flow * 9.0)))) * step(0.5, slow);
	float breath = 0.75 + 0.25 * sin(TIME * 0.7 + at.y * 0.4);
	ALBEDO = mix(deep * (0.7 + 0.8 * slow), foam, clamp(white * 0.75 + spark, 0.0, 1.0)) * 1.15;
	ALPHA = smoothstep(0.0, 0.3, shore) * COLOR.a * clamp(0.2 + 0.4 * slow * breath + 0.38 * white + spark, 0.0, 0.95);
}
