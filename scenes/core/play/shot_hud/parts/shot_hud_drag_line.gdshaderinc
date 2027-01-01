// The dashed line from the cancel circle to the dot: square dashes that move toward the
// ball. The quad's local X runs from the circle to the dot. ShotHudDragLine sets the
// parameters (SHOT-04, ARC-13).

#include "res://utils/shaders/dashes.gdshaderinc"

uniform float line_opacity : hint_range(0.0, 1.0) = 0.8;
uniform float dash_length = 0.015;
uniform float dash_gap = 0.01;
// Metres per second toward the ball.
uniform float flow_speed = 0.05;

// Returns how much of the shape covers the fragment at `at`, in metres from the quad's centre,
// `time` seconds on.
float drag_line(vec2 at, float time) {
	// From the circle (0) to the dot. Adding time moves the dashes back toward the circle.
	float from_circle = at.x + size.x * 0.5;
	return armed * line_opacity
			* dashes(from_circle + time * flow_speed, dash_length, dash_gap);
}
