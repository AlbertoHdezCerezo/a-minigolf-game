// The dashed line from the cancel circle to the dot: square dashes that move toward the
// ball. The quad's local X runs from the circle to the dot. ShotHudDragLine sets the
// parameters (SHOT-04, ARC-13).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

#include "res://scenes/core/shot_hud/shot_hud_part.gdshaderinc"
#include "res://utils/shaders/dashes.gdshaderinc"

uniform float line_opacity : hint_range(0.0, 1.0) = 0.8;
uniform float dash_length = 0.015;
uniform float dash_gap = 0.01;
// Metres per second toward the ball.
uniform float flow_speed = 0.05;

void vertex() {
	POSITION = in_front_of_everything(
			PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), IN_SHADOW_PASS);
}

void fragment() {
	vec2 at = plane_position(UV);
	// From the circle (0) to the dot. Adding time moves the dashes back toward the circle.
	float from_circle = at.x + size.x * 0.5;
	ALBEDO = color.rgb;
	ALPHA = drawn_alpha(
			color.a * opacity * armed * line_opacity
			* dashes(from_circle + TIME * flow_speed, dash_length, dash_gap),
			IN_SHADOW_PASS);
}
