shader_type spatial;
// Fur, skin, shell and leather that have seen some weather. Drawn from the shape itself, no textures.
#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.5);
uniform float rough = 0.9;
uniform float lit = 0.0;  // shines a little by itself, for things you have to find in the dark
uniform int kind = 0;  // 0 matted fur, 1 blotchy skin, 2 scratched shell, 3 scuffed leather and felt, 4 a tired eye

varying vec3 place;
varying vec3 out_;

void vertex() {
	place = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	out_ = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	// Round the shape and down it, in metres; the seam is at the back.
	vec2 at = vec2(atan(place.x, -place.z) * max(length(place.xz), 0.04), place.y);
	vec2 blot = at * 9.0 + place.z * vec2(5.0, 3.0);
	float dirt = grime(blot);
	vec3 c = mix(color, vec3(dot(color, vec3(0.3, 0.55, 0.15))) * vec3(1.08, 0.96, 0.78), 0.22);
	vec3 dust = vec3(0.52, 0.42, 0.29);
	float shine = rough;
	if (kind == 4) {
		float edge = smoothstep(0.35, 1.0, length(place.xy) / max(length(place), 0.001));
		float veins = smoothstep(0.62, 0.8, patches(at * vec2(95.0, 42.0) + 3.0));
		c = mix(color, vec3(0.78, 0.62, 0.36), 0.12 + 0.25 * edge * dirt);
		c = mix(c, vec3(0.62, 0.16, 0.1), 0.35 * veins * edge);
	} else {
		c *= mix(0.64, 1.06, smoothstep(0.28, 0.68, dirt));
		if (kind == 0) {  // clumps of hair
			float hair = patches(at * vec2(52.0, 11.0) + dirt * 2.0);
			c *= 0.68 + 0.6 * hair;
			c *= 0.88 + 0.24 * patches(at * vec2(150.0, 30.0));
		} else if (kind == 1) {
			c = mix(c, color * vec3(0.42, 0.45, 0.35), 0.75 * smoothstep(0.56, 0.68, patches(at * 21.0 + 5.0)));
			c *= 0.85 + 0.3 * patches(at * 80.0);
		} else {
			float scratch = smoothstep(0.74, 0.86, patches(vec2(at.x + at.y * 0.6, at.y - at.x * 0.4) * vec2(16.0, 60.0) + place.z * 9.0));
			c = mix(c, color * 1.3 + 0.04, 0.45 * scratch);
			shine = mix(rough, 0.95, smoothstep(0.4, 0.6, dirt));
		}
		// Trail dust lies on top of everything.
		c = mix(c, dust * (0.7 + 0.5 * dirt), 0.2 * smoothstep(0.1, 0.95, out_.y) * smoothstep(0.35, 0.65, grime(blot * 1.3 + 11.0)));
	}
	ALBEDO = kind == 4 ? c : c * vec3(0.96, 0.9, 0.81) * (kind == 3 ? 0.82 : 1.0);
	ROUGHNESS = shine;
	EMISSION = ALBEDO * lit;
}
