shader_type spatial;
// Bamboo, in its own space: a dark joint every so often, and no two canes quite the same colour.

uniform vec3 color : source_color = vec3(0.6, 0.55, 0.25);

varying float along;
varying flat float luck;

void vertex() {
	along = VERTEX.y * length(MODEL_MATRIX[1].xyz);
	luck = fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.99, 78.23, 37.7))) * 4375.5);
}

void fragment() {
	float joint = abs(fract(along * 1.7 + luck) - 0.5);
	vec3 c = color * (0.78 + 0.4 * luck) * (0.9 + 0.2 * fract(along * 1.7 + luck));
	ALBEDO = mix(c * 0.35, c, smoothstep(0.02, 0.06, joint));
	ROUGHNESS = 0.6;
}
