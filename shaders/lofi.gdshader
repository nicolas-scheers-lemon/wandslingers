shader_type canvas_item;
// Chunky pixels, ordered dithering and a reduced palette over the 3D view only.
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float rows = 300.0;   // lower = chunkier
uniform float levels = 20.0;  // lower = fewer colours

float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

void fragment() {
	vec2 grid = vec2(floor(rows * SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x), rows);
	vec2 cell = floor(SCREEN_UV * grid);
	vec3 c = textureLod(screen, (cell + 0.5) / grid, 0.0).rgb;
	c = floor(c * levels + bayer4(cell)) / levels;
	vec2 v = SCREEN_UV - 0.5;
	COLOR = vec4(c * (1.0 - dot(v, v) * 0.55), 1.0);
}
