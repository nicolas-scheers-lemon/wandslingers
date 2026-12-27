shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A mark on the floor that fills up, and then something comes out of it. See floor_marks.gd.
#include "grit.gdshaderinc"

uniform bool line = false;  // or a disc
uniform float size = 1.0;  // radius, or length
uniform float wide = 0.5;  // half the width of a line
uniform bool jagged = false;
uniform vec3 color : source_color = vec3(1.0, 0.5, 0.2);
uniform float fill = 0.0;  // 1 is now
uniform float spent = 0.0;  // 1 is gone
uniform float salt = 0.0;

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	vec2 at = (floor(place * 9.0) + 0.5) / 9.0;
	float rough = (patches(at * 2.3 + salt) - 0.5) * 0.22;
	float inside;
	float part;
	if (line) {
		float along = size * 0.5 - at.y;
		float bend = jagged ? (patches(vec2(along * 1.5, salt)) - 0.5) * 0.7 : 0.0;
		inside = min(wide - abs(at.x + bend) + rough, min(along, size - along) + rough);
		part = along / size;
	} else {
		inside = size - length(at) + rough;
		part = length(at) / size;
	}
	if (inside < 0.0) {
		discard;
	}
	float rim = step(inside, 0.17);
	float full = step(part, fill);
	float seen = max(rim * 0.95, 0.14 + 0.42 * full);
	if (fill >= 1.0) {
		seen = 0.95 * (1.0 - spent) * step(spent * 0.9, patches(at * 3.1 + salt) + 0.25);
	}
	ALBEDO = color * (0.7 + 0.6 * full + rim * 0.5);
	ALPHA = seen;
}
