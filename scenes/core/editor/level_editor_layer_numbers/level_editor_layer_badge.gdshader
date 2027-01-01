// The round badge behind the number of a layer: it faces the camera, keeps its size in the
// world, and nothing of the level hides it. Drawn on a flat mesh one unit wide and tall. A
// badge wider than tall has round ends. EDIT-05.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;

// How much larger than the badge the mesh is, so its edge is smoothed and not cut.
const float MARGIN = 1.2;

instance uniform vec4 color : source_color = vec4(1.0);
// In metres.
instance uniform vec2 size = vec2(0.05);

// The place of the fragment from the middle of the badge, in metres.
varying vec2 place;

void vertex() {
	place = VERTEX.xy * size * MARGIN;
	VERTEX.xy = place;
	MODELVIEW_MATRIX = VIEW_MATRIX
			* mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float radius = size.y * 0.5;
	float past_middle = max(abs(place.x) - (size.x * 0.5 - radius), 0.0);
	float from_edge = length(vec2(past_middle, place.y)) - radius;
	ALBEDO = color.rgb;
	ALPHA = color.a * clamp(0.5 - from_edge / fwidth(from_edge), 0.0, 1.0);
}
