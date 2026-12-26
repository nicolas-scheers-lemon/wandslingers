shader_type spatial;
// Scuffed leather, tarnished metal and the edges of old paper.
#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.4);
uniform float layers = 0.0;  // lines of stacked pages

varying vec3 place;

void vertex() {
	place = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec2 at = place.xz + place.y * vec2(1.7, 0.6) + NODE_POSITION_WORLD.xz;
	vec3 c = color * mix(0.35, 1.15, smoothstep(0.25, 0.7, grime(at * 9.0)));
	c = mix(c, color * 1.9 + 0.04, 0.55 * smoothstep(0.72, 0.86, patches(at * vec2(70.0, 16.0))));  // scratches
	c *= 0.75 + 0.4 * patches(at * 150.0);
	c *= 1.0 - 0.5 * layers * step(0.5, patches(vec2(place.y * 260.0, (place.x + place.z) * 3.0)));
	ALBEDO = c;
	ROUGHNESS = 0.95;
}
