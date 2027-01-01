// The level editor's grid: the lines between the cells of one layer, and a frame round the
// area it covers. It is quiet on purpose: thin lines that fade out past the area and
// towards the edges of the screen, so the level stands out and the controls stay clear.
// Drawn on a flat mesh one unit wide, which LevelEditorGrid stretches over the area and the
// fade. EDIT-02.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// The side of a cell. Cells are centred on whole multiples of it.
uniform float tile_size = 0.25;
// The middle and the size of the area the lines show on at full strength, on the grid.
uniform vec2 area_center = vec2(0.0);
uniform vec2 area_size = vec2(4.0);
// How far past the area the lines take to fade out.
uniform float fade_distance = 1.5;
// How far from the edges of the screen all of it starts to fade, as a share of its size.
uniform float edge_fade = 0.25;
uniform vec4 line_color : source_color = vec4(1.0);
uniform vec4 frame_color : source_color = vec4(1.0);
// In pixels of the screen.
uniform float line_width = 1.0;
uniform float frame_width = 2.5;

// The place of the fragment on the grid.
varying vec2 place;

void vertex() {
	place = area_center + VERTEX.xz * (area_size + 2.0 * fade_distance);
}

void fragment() {
	vec2 cell = place / tile_size;
	// How many pixels one cell takes, each way. The length of the change, not fwidth, which
	// would thin the lines when the view is turned.
	vec2 cells_per_pixel = vec2(
			length(vec2(dFdx(cell.x), dFdy(cell.x))), length(vec2(dFdx(cell.y), dFdy(cell.y))));
	vec2 pixels_per_cell = 1.0 / max(cells_per_pixel, vec2(0.00001));
	// 0 on the border between two cells, growing by one for each pixel away from it.
	vec2 from_border = abs(fract(cell) - 0.5) * pixels_per_cell;
	float nearest = min(from_border.x, from_border.y);
	float line = 1.0 - clamp(nearest - (line_width - 1.0) * 0.5, 0.0, 1.0);
	// How far past the area the fragment is, each way: below zero inside it.
	vec2 past = abs(place - area_center) - area_size * 0.5;
	float fade = 1.0 - smoothstep(0.0, max(fade_distance, 0.00001), length(max(past, vec2(0.0))));
	vec2 from_screen_edge = min(SCREEN_UV, 1.0 - SCREEN_UV);
	vec2 in_screen = smoothstep(vec2(0.0), vec2(max(edge_fade, 0.00001)), from_screen_edge);
	float clear_of_controls = in_screen.x * in_screen.y;

	// Pixels from the edge of the area, on either side of it.
	vec2 past_pixels = past / tile_size * pixels_per_cell;
	float from_edge = abs(max(past_pixels.x, past_pixels.y));
	float frame = 1.0 - clamp(from_edge - (frame_width - 1.0) * 0.5, 0.0, 1.0);

	float line_alpha = line * fade * clear_of_controls * line_color.a;
	float frame_alpha = frame * clear_of_controls * frame_color.a;
	ALPHA = max(line_alpha, frame_alpha);
	ALBEDO = frame_alpha > line_alpha ? frame_color.rgb : line_color.rgb;
}
