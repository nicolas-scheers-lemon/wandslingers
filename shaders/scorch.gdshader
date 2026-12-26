shader_type spatial;
render_mode unshaded;
// The same burning for buttons, boots and hats: laid over whatever they are made of.
#include "burn.gdshaderinc"

varying float above;
varying vec3 pos;

void vertex() {
	pos = VERTEX;
	above = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float over = charred(above, pos);
	if (over < 0.0) {
		discard;
	}
	ALBEDO = vec3(0.022, 0.016, 0.02) + embers(over, pos, -VERTEX.z, TIME);
	ALPHA = 0.93;
}
