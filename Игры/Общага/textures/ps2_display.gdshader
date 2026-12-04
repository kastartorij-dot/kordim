shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float virtual_lines : hint_range(240.0, 720.0, 1.0) = 480.0;
uniform float scan_strength : hint_range(0.0, 0.08) = 0.026;

float luma(vec3 rgb) {
	return dot(rgb, vec3(0.299, 0.587, 0.114));
}

vec3 read_cell(vec2 cell, vec2 grid) {
	return textureLod(screen_tex, (clamp(cell, vec2(0.0), grid - 1.0) + 0.5) / grid, 0.0).rgb;
}

void fragment() {
	// Keep the coarse raster square at any window aspect, without downscaling the HUD.
	float lines = min(virtual_lines, 1.0 / SCREEN_PIXEL_SIZE.y);
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 grid = vec2(max(1.0, floor(lines * aspect + 0.5)), lines);
	vec2 pixel = SCREEN_UV * grid - 0.5;
	vec2 cell = floor(pixel);
	vec2 crossfade = smoothstep(vec2(0.12), vec2(0.88), fract(pixel));
	vec3 a = read_cell(cell, grid);
	vec3 b = read_cell(cell + vec2(1.0, 0.0), grid);
	vec3 c = read_cell(cell + vec2(0.0, 1.0), grid);
	vec3 d = read_cell(cell + vec2(1.0, 1.0), grid);
	vec3 col = mix(mix(a, b, crossfade.x), mix(c, d, crossfade.x), crossfade.y);

	// Bleed chroma by a fraction of a pixel, not the whole image.
	float y = luma(col);
	vec3 shifted = mix(a, c, crossfade.y);
	vec3 chroma = mix(col - vec3(y), shifted - vec3(luma(shifted)), 0.16) * 0.93;

	// A static ordered dither instead of noisy, flickering grain.
	vec2 pattern = mod(floor(SCREEN_UV * grid * 2.0), 2.0);
	float threshold = (mod(pattern.x + pattern.y, 2.0) * 2.0 + pattern.y + 0.5) * 0.25 - 0.5;
	float soft_y = floor(clamp(y, 0.0, 1.0) * 80.0 + 0.5 + threshold * 0.55) / 80.0;
	float line_shape = 0.5 + 0.5 * cos(TAU * SCREEN_UV.y * grid.y);
	float scan_amount = scan_strength * smoothstep(1.15, 1.85, 1.0 / (grid.y * SCREEN_PIXEL_SIZE.y));
	COLOR = vec4(clamp((vec3(soft_y) + chroma) * (1.0 - line_shape * scan_amount), 0.0, 1.0), 1.0);
}
