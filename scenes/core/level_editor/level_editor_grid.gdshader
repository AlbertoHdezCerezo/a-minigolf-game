// The editor's grid: the lines between the cells of the layer being edited. It is quiet on
// purpose: thin lines, strongest in the middle of the screen and gone towards its edges, so
// the level stands out and the grid has no edge.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// The side of a cell. Cells are centred on whole multiples of it.
uniform float tile_size = 0.25;
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 0.3);
// Where the plane the grid is drawn on ends, from the middle of the level.
uniform float fade_radius = 5.8;
// The share of the screen, from its middle, the grid shows on: an ellipse, full strength
// in its inner part and fading out to its rim.
uniform vec2 screen_reach = vec2(0.52, 0.56);
uniform float full_strength_share = 0.3;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = world.xz / tile_size;
	// 0 on the border between two cells, growing by one for each pixel away from it.
	vec2 from_border = abs(fract(cell) - 0.5) / fwidth(cell);
	float line = 1.0 - min(min(from_border.x, from_border.y), 1.0);
	float from_middle = length((SCREEN_UV - 0.5) / screen_reach);
	float on_screen = 1.0 - clamp(
			(from_middle - full_strength_share) / (1.0 - full_strength_share), 0.0, 1.0);
	float on_plane = 1.0 - smoothstep(fade_radius * 0.8, fade_radius, length(world.xz));
	ALBEDO = line_color.rgb;
	ALPHA = line * on_screen * on_plane * line_color.a;
}
