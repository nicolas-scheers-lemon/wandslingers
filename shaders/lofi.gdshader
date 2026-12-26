shader_type canvas_item;
// Chunky pixels, ordered dithering and a reduced palette over the 3D view only.
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float rows = 300.0;   // lower = chunkier
uniform float levels = 20.0;  // lower = fewer colours
// The open book has big pixels of its own, so inside these four corners the screen is left finer.
uniform vec2 corners[4];
uniform vec2 wand_corners[4];  // but the wand over it is as coarse as the rest
uniform float page_rows = 300.0;

float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

bool within(vec2 p, vec2 around[4]) {
	for (int i = 0; i < 4; i++) {
		vec2 side = around[(i + 1) % 4] - around[i];
		vec2 to = p - around[i];
		if (side.x * to.y - side.y * to.x <= 0.0) {
			return false;
		}
	}
	return true;
}

void fragment() {
	float fine = within(SCREEN_UV, corners) && !within(SCREEN_UV, wand_corners) ? page_rows : rows;
	vec2 grid = vec2(floor(fine * SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x), fine);
	vec2 cell = floor(SCREEN_UV * grid);
	vec3 c = textureLod(screen, (cell + 0.5) / grid, 0.0).rgb;
	c = floor(c * levels + bayer4(cell)) / levels;
	vec2 v = SCREEN_UV - 0.5;
	COLOR = vec4(c * (1.0 - dot(v, v) * 0.55), 1.0);
}
