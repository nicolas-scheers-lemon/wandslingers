shader_type canvas_item;
// A cheap little video camera strapped to your back: straight things bow outwards near the edges, and the tape is worn.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float angle = 1.0;  // from the middle of the picture to its corners, in radians; 0 is flat
uniform float noise = 0.5;  // 0 is a clean picture, 1 a tape on its last legs

const float ROWS = 300.0;  // as coarse as lofi.gdshader, which comes after this

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Smooth from one lump to the next along a line.
float lumps(float x, float seed) {
	float f = fract(x);
	return mix(hash(vec2(floor(x), seed)), hash(vec2(floor(x) + 1.0, seed)), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	vec2 shape = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float tick = floor(mod(TIME, 60.0) * 24.0);  // new noise 24 times a second, however fast the game runs
	vec2 cell = floor(SCREEN_UV * shape * ROWS);

	// Now and then a creased bit of tape rolls down the picture, and only there the lines slip sideways.
	float roll = mod(TIME, 11.0) / 3.0 - 0.1;
	float crease = smoothstep(0.05, 0.0, abs(SCREEN_UV.y - roll));
	float slip = (hash(vec2(cell.y, tick)) - 0.5) * 0.0148 * crease;

	vec2 v = SCREEN_UV - 0.5;
	// The game makes a flat picture; look up where a round lens would see each spot. Middle and corners stay put.
	float r = max(length(v * shape) * 2.0 / length(shape), 0.0001);
	vec2 at = angle > 0.001 ? v * tan(r * angle) / (r * tan(angle)) : v;
	float round_ = smoothstep(0.0, 0.3, angle);
	vec2 fringe = at * r * r * 0.006 * round_;  // cheap glass: the colours part near the edge
	at.x += slip * noise;
	fringe.x += 0.0016 * noise;  // and on tape they never quite line up
	vec3 c = vec3(
		textureLod(screen, 0.5 + at + fringe, 0.0).r,
		textureLod(screen, 0.5 + at, 0.0).g,
		textureLod(screen, 0.5 + at - fringe, 0.0).b);

	// Grain, most of it in the dark; blotches of wrong colour, longer than they are high; white specks in the crease.
	float light = dot(c, vec3(0.3, 0.59, 0.11));
	float grain = hash(cell + tick * vec2(17.0, 59.0)) - 0.5;
	vec2 blot = vec2(cell.x / 7.0, floor(cell.y / 2.0) + tick * 31.0);
	vec3 stain = vec3(lumps(blot.x, blot.y), 0.5, lumps(blot.x, blot.y + 7000.0)) - 0.5;
	c += (grain * 0.17 + stain * 0.13) * noise * mix(1.0, 0.7, smoothstep(0.0, 0.7, light));
	c += step(0.985, hash(vec2(floor(cell.x / 5.0), cell.y + tick * 13.0))) * crease * 0.5 * noise;
	COLOR = vec4(max(c, 0.0) * (1.0 - 0.45 * round_ * smoothstep(0.55, 1.05, r)), 1.0);
}
