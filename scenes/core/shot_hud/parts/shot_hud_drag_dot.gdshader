// The dot under the finger, faint until the shot is armed. ShotHudDragDot sets the
// parameters (SHOT-04, ARC-13).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

#include "res://scenes/core/shot_hud/shot_hud_part.gdshaderinc"

uniform float radius = 0.008;
uniform float opacity_idle : hint_range(0.0, 1.0) = 0.4;
uniform float opacity_armed : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	POSITION = in_front_of_everything(
			PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), IN_SHADOW_PASS);
}

void fragment() {
	float to_edge = length(plane_position(UV)) - radius;
	ALBEDO = color.rgb;
	ALPHA = drawn_alpha(
			color.a * opacity * mix(opacity_idle, opacity_armed, armed) * coverage(to_edge),
			IN_SHADOW_PASS);
}
