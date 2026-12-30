// The highlight of one cell of the level editor's grid: an outline with a faint fill. Drawn
// on a flat mesh one unit wide, which LevelEditorGrid stretches over one cell. EDIT-02.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// How far past each side of the cell the mesh reaches, in cells, so the outline's outer
// edge is smoothed by the shader and not cut by the mesh.
const float MARGIN = 0.125;

// The colour of the outline, with its opacity.
uniform vec4 outline_color : source_color = vec4(1.0);
uniform float fill_opacity = 0.16;
// In pixels of the screen.
uniform float outline_width = 2.0;

// The place of the fragment from the middle of the cell, in cells.
varying vec2 place;

void vertex() {
	place = VERTEX.xz * (1.0 + 2.0 * MARGIN);
	VERTEX.xz = place;
}

void fragment() {
	vec2 cells_per_pixel = vec2(
			length(vec2(dFdx(place.x), dFdy(place.x))), length(vec2(dFdx(place.y), dFdy(place.y))));
	// Pixels inside the cell, from its nearest side: below zero outside it.
	vec2 inside = (0.5 - abs(place)) / max(cells_per_pixel, vec2(0.00001));
	float from_side = min(inside.x, inside.y);
	float cell = clamp(from_side + 0.5, 0.0, 1.0);
	float outline = cell * (1.0 - clamp(from_side - outline_width, 0.0, 1.0));
	ALBEDO = outline_color.rgb;
	ALPHA = max(outline * outline_color.a, cell * fill_opacity);
}
