shader_type spatial;
// One of a thousand torii. Everyone who gave one had their name written on the back of its posts.
#include "grit.gdshaderinc"

uniform vec3 color : source_color = vec3(0.72, 0.15, 0.05);
uniform vec3 other : source_color = vec3(0.15, 0.85, 1.0);
uniform float neon = 0.0;

varying vec3 place;
varying vec3 out_;
varying flat vec4 own;  // x: how many metres along, y: luck

void vertex() {
	place = VERTEX;
	out_ = NORMAL;
	own = INSTANCE_CUSTOM;
}

void fragment() {
	// they would be in front of your nose all the time: a hole around the camera, and around what it looks at
	float near = length(VERTEX);
	float line = distance(VERTEX, vec3(-0.8, -0.2, -4.0) * clamp(dot(VERTEX, vec3(-0.8, -0.2, -4.0)) / 16.68, 0.0, 1.0));
	float there = min(smoothstep(0.9, 2.4, near), smoothstep(0.5, 1.0, line));
	if (there < 0.05 + 0.9 * fract(52.9829 * fract(dot(floor(FRAGCOORD.xy / 3.0), vec2(0.06711, 0.00584))))) {
		discard;
	}
	float wear = grime(place.xy * 1.6 + own.y * 60.0);
	vec3 c = color * (0.7 + 0.5 * own.y) * (0.65 + 0.7 * wear);
	c = mix(c, vec3(0.36, 0.2, 0.13), smoothstep(0.62, 0.78, wear + 0.18 * step(0.8, own.y)));  // the oldest lost their paint
	c = mix(c, vec3(0.1, 0.14, 0.09), smoothstep(0.9, 0.2, place.y) * 0.6);
	vec3 light = vec3(0.0);
	float side = abs(place.x) - 1.75;
	if (neon > 0.5) {
		float wave = 0.5 + 0.5 * sin(own.x * 0.32 - TIME * 2.2);  // runs along with you
		vec3 glow = mix(color, other, step(0.55, fract(own.x / 17.0)));
		c = vec3(0.05, 0.05, 0.08);
		light = glow * (0.16 + 1.0 * wave * wave * wave) * step(0.0, place.y);
		light *= step(0.35, abs(out_.x)) * 0.7 + 0.3 + 0.8 * step(0.8, fract(place.y * 0.9)) * step(place.y, 2.9);
	} else if (out_.z < -0.3 && place.y > 0.7 && place.y < 2.9 && abs(side) < 0.12) {  // you read them on the way back, as you should
		vec2 at = vec2(side / 0.2 + 0.5, place.y / 0.26);
		vec2 dot_ = floor(vec2(at.x, fract(at.y)) * 5.0);
		c = mix(c, vec3(0.03), step(0.5, speck(dot_ + floor(at.y) * 7.0 + own.y * 90.0)) * step(dot_.y, 3.5));
	}
	ALBEDO = c;
	EMISSION = light;
	ROUGHNESS = 0.85;
}
