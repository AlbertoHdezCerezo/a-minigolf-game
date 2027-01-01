// The start of a ramp, out of the side a click would pick: a slope in the colour of the floors
// that fades away. Drawn on a flat mesh one unit wide, which LevelEditorRampCursor leans from
// the side, at its near edge. EDIT-09.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

global uniform vec4 floor_top_color : source_color;

uniform float opacity = 0.9;

void fragment() {
	ALBEDO = floor_top_color.rgb;
	ALPHA = opacity * (1.0 - UV.y);
}
