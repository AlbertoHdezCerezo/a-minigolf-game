// The editor's grid: the lines between the cells of the layer being edited, fading with the
// distance from the middle of the level so the grid has no edge.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// The side of a cell. Cells are centred on whole multiples of it.
uniform float tile_size = 0.25;
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 0.55);
// Where the grid is gone, from the middle of the level.
uniform float fade_radius = 2.6;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = world.xz / tile_size;
	// 0 on the border between two cells, growing by one for each pixel away from it.
	vec2 from_border = abs(fract(cell) - 0.5) / fwidth(cell);
	float line = 1.0 - min(min(from_border.x, from_border.y), 1.0);
	float fade = 1.0 - smoothstep(fade_radius * 0.35, fade_radius, length(world.xz));
	ALBEDO = line_color.rgb;
	ALPHA = line * fade * line_color.a;
}
