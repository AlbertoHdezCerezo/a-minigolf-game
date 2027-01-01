// The flat shapes of the aim: the cancel circle, the direction arrow, the dot under the finger, the
// dashed line and the power arc. They share one shader, as the engine keeps several large programs
// for each (PLAT-08); `shape` says which one a part is, and each is drawn by its own include.
// The parts of the ShotHud set the parameters (SHOT-04 to SHOT-06, ARC-13).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

#include "res://scenes/core/play/shot_hud/shot_hud_part.gdshaderinc"

// The values of `shape`.
const int CANCEL_CIRCLE = 0;
const int DIRECTION_ARROW = 1;
const int DRAG_DOT = 2;
const int DRAG_LINE = 3;
const int POWER_ARC = 4;

uniform int shape : hint_range(0, 4) = 0;
// Of the circle, the dot and the arc, and how thick the line of the circle and the arc is.
uniform float radius = 0.08;
uniform float width = 0.004;
// Of the circle and the dot, while the shot is not armed and once it is.
uniform float opacity_idle : hint_range(0.0, 1.0) = 0.4;
uniform float opacity_armed : hint_range(0.0, 1.0) = 1.0;

#include "shot_hud_cancel_circle.gdshaderinc"
#include "shot_hud_direction_arrow.gdshaderinc"
#include "shot_hud_drag_dot.gdshaderinc"
#include "shot_hud_drag_line.gdshaderinc"
#include "shot_hud_power_arc.gdshaderinc"

void vertex() {
	POSITION = in_front_of_everything(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec2 at = plane_position(UV);
	float shown = 0.0;
	if (shape == CANCEL_CIRCLE) {
		shown = cancel_circle(at);
	} else if (shape == DIRECTION_ARROW) {
		shown = direction_arrow(at);
	} else if (shape == DRAG_DOT) {
		shown = drag_dot(at);
	} else if (shape == DRAG_LINE) {
		shown = drag_line(at, TIME);
	} else if (shape == POWER_ARC) {
		shown = power_arc(at);
	}
	ALBEDO = color.rgb;
	ALPHA = color.a * opacity * shown;
}
