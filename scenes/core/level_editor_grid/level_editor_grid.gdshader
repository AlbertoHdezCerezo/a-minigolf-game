// The level editor's grid: the lines between the cells of one layer, and one cell filled as
// the highlight. It is quiet on purpose: thin lines that fade out past the area they cover,
// so the level stands out and the grid has no edge. Drawn on a flat mesh one unit wide,
// which LevelEditorGrid stretches over the area and the fade. EDIT-02.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// The side of a cell. Cells are centred on whole multiples of it.
uniform float tile_size = 0.25;
// The middle and the size of the area the lines show on at full strength, on the grid.
uniform vec2 area_center = vec2(0.0);
uniform vec2 area_size = vec2(4.0);
// How far past the area the lines take to fade out.
uniform float fade_distance = 1.5;
uniform vec4 line_color : source_color = vec4(1.0);
// In pixels of the screen.
uniform float line_width = 1.0;
uniform vec4 highlight_color : source_color = vec4(1.0);
// The middle of the highlighted cell, on the grid, and whether one is highlighted.
uniform vec2 highlight_center = vec2(0.0);
uniform bool is_highlighting = false;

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
	vec2 outside = max(abs(place - area_center) - area_size * 0.5, vec2(0.0));
	float fade = 1.0 - smoothstep(0.0, max(fade_distance, 0.00001), length(outside));
	float line_alpha = line * fade * line_color.a;

	// Pixels inside the highlighted cell, from its nearest border.
	vec2 inside = (0.5 - abs(place - highlight_center) / tile_size) * pixels_per_cell;
	float fill = clamp(min(inside.x, inside.y) + 0.5, 0.0, 1.0) * float(is_highlighting);
	float fill_alpha = fill * highlight_color.a;

	ALPHA = fill_alpha + line_alpha * (1.0 - fill_alpha);
	ALBEDO = mix(line_color.rgb, highlight_color.rgb, fill_alpha / max(ALPHA, 0.00001));
}
