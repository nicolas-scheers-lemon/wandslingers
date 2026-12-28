shader_type spatial;
render_mode unshaded, shadows_disabled;
// A lump of real fire: licking tongues that stream off the back (+Z), white hot inside and red at the tips.

uniform float burnt = 0.0;  // 0 blazes, 1 is burnt out
uniform float fox = 0.0;    // 1 for the cold fire of a fox spirit
uniform float tail = 1.0;   // how far the tongues stream back

varying vec3 place;

float hash(vec3 p) {
	p = fract(p * 0.3183 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	place = VERTEX;
	vec3 way = normalize(VERTEX);
	float lick = noise(way * 2.6 + vec3(0.0, 0.0, -TIME * 7.0));
	VERTEX *= 0.8 + 0.5 * lick;
	VERTEX.z += tail * max(0.0, way.z + 0.15) * lick * length(place) * 3.0;
}

void fragment() {
	vec3 way = normalize(place);
	float lick = noise(way * 3.4 + vec3(0.0, 0.0, -TIME * 8.0)) * 0.65 + noise(way * 7.0 + vec3(0.0, TIME * 3.0, -TIME * 12.0)) * 0.35;
	float heat = lick + 0.75 * pow(abs(dot(NORMAL, VIEW)), 1.5) - 0.35 * tail * max(0.0, way.z) - burnt * 1.5;
	if (heat < 0.3) {
		discard;
	}
	vec3 c = heat > 0.98 ? vec3(1.5, 1.35, 0.7) : heat > 0.74 ? vec3(1.4, 0.75, 0.12) : heat > 0.5 ? vec3(1.2, 0.3, 0.03) : vec3(0.55, 0.07, 0.02);
	ALBEDO = mix(c, vec3(c.b * 1.2 + c.g * 0.25, c.g * 0.95 + 0.06, c.r * 1.05), fox);
}
