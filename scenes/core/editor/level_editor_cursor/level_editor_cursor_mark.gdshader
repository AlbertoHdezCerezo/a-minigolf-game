// A mark of the level editor's cursor: an outline with a faint fill. Drawn on a flat mesh one
// unit wide, which LevelEditorCursor stretches over a tile and leans as its floor does.
// EDIT-04.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// How far past each side of the tile the mesh reaches, in tiles, so the outline's outer
// edge is smoothed by the shader and not cut by the mesh.
const float MARGIN = 0.125;

// The colour of the outline, with its opacity.
uniform vec4 color : source_color = vec4(1.0);
uniform float fill_opacity = 0.16;
// In pixels of the screen.
uniform float outline_width = 2.0;
// How many dashes a side has, or none for a whole line.
uniform float dashes = 0.0;

// The place of the fragment from the middle of the tile, in tiles.
varying vec2 place;

void vertex() {
	place = VERTEX.xz * (1.0 + 2.0 * MARGIN);
	VERTEX.xz = place;
}

void fragment() {
	vec2 tiles_per_pixel = vec2(
			length(vec2(dFdx(place.x), dFdy(place.x))), length(vec2(dFdx(place.y), dFdy(place.y))));
	// Pixels inside the tile, from its nearest side: below zero outside it.
	vec2 inside = (0.5 - abs(place)) / max(tiles_per_pixel, vec2(0.00001));
	float from_side = min(inside.x, inside.y);
	float tile = clamp(from_side + 0.5, 0.0, 1.0);
	float outline = tile * (1.0 - clamp(from_side - outline_width, 0.0, 1.0));
	// Along the nearest side, from its middle, so a corner is always whole.
	float along = inside.x < inside.y ? place.y : place.x;
	if (dashes > 0.0 && abs(fract(along * dashes) - 0.5) > 0.3) {
		outline = 0.0;
	}
	ALBEDO = color.rgb;
	ALPHA = max(outline * color.a, tile * fill_opacity);
}
