shader_type spatial;
render_mode unshaded, shadows_disabled;
// The dead who still come to watch. They sway while nothing happens. Give them something to cheer for and they
// leap, twist and wave their arms; some turn somersaults, and a few lose themselves and go straight up.

uniform float cheer = 0.0;

varying float up;

float luck(float seed) {
	return fract(sin(seed) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID);
	float own = luck(id * 12.9898 + 1.0);
	float kind = luck(id * 78.233 + 2.0);
	up = VERTEX.y;
	float wild = cheer * (0.55 + 0.45 * luck(id * 3.71 + 4.0));

	// Arms are marked in the colour's alpha. They are tucked away until needed.
	if (COLOR.a < 0.9) {
		float side = sign(VERTEX.x);
		vec2 shoulder = vec2(0.2 * side, 0.62);
		vec2 arm = (VERTEX.xy - shoulder) * smoothstep(0.02, 0.3, cheer);
		float wave = side * (0.5 * sin(TIME * (11.0 + 5.0 * own) + own * 50.0 + side) - 0.55);
		VERTEX.xy = shoulder + mat2(vec2(cos(wave), sin(wave)), vec2(-sin(wave), cos(wave))) * arm;
	}

	// One jump is one time round for "beat", so a somersault ends just as they land.
	float beat = TIME * (1.7 + 1.1 * own) + own * 17.0;
	float leap = abs(sin(beat * PI));
	float height = 0.35 + 1.35 * own * own;
	if (kind > 0.95) {
		height = 5.0;
	} else if (kind > 0.8) {
		height = 2.3;
	}
	if (kind > 0.8 && cheer > 0.12) {
		float turn = fract(beat) * TAU * (kind > 0.9 ? 1.0 : -1.0);
		vec3 middle = vec3(0.0, 0.7, 0.0);
		mat3 roll = mat3(vec3(1, 0, 0), vec3(0, cos(turn), sin(turn)), vec3(0, -sin(turn), cos(turn)));
		VERTEX = middle + roll * (VERTEX - middle);
		NORMAL = roll * NORMAL;
	}
	float twist = 0.9 * wild * sin(TIME * (6.0 + 4.0 * kind) + kind * 60.0);
	mat2 spin = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist)));
	VERTEX.xz = spin * VERTEX.xz;
	NORMAL.xz = spin * NORMAL.xz;

	VERTEX.y *= 0.9 + 0.35 * own;
	VERTEX.y *= 1.0 + wild * 0.45 * (leap - 0.45);  // squashed on the ground, stretched in the air
	VERTEX.x += sin(TIME * 1.3 + own * 30.0 + VERTEX.y) * 0.05 * VERTEX.y + sin(TIME * 7.0 + own * 90.0) * 0.16 * wild * VERTEX.y;
	VERTEX.y += abs(sin(TIME * (3.2 + own * 1.6) + own * 40.0)) * 0.04 + leap * height * wild;
}

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = COLOR.rgb * (0.3 + 0.35 * edge + 0.45 * cheer) * (0.35 + 0.65 * smoothstep(0.0, 0.9, up));
}
