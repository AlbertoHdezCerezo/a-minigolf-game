// Pull back to aim: the finger goes down by the ball, pulls back, and swings to one side
// and the other, with the arrow that says where the ball will go (HUD-03, SHOT-01).
shader_type canvas_item;

#include "gesture_icon.gdshaderinc"

const vec2 BALL = vec2(12.0, 12.0);
const float BALL_RADIUS = 3.0;
// Where the finger ends its pull, and how far back along it the finger starts.
const vec2 PULLED = vec2(25.0, 25.0);
const vec2 PULL = vec2(5.5, 5.5);

// How far the aim swings to each side, in radians: 0 only pulls back.
uniform float swing = 0.349;

void fragment() {
	float pixel = ICON_PIXEL;
	vec2 at = UV * ICON_UNITS;
	float pressed = span(phase, 0.06, 0.13) - span(phase, 0.86, 0.93);
	float pulled = span(phase, 0.18, 0.38) - span(phase, 0.93, 1.0);
	float armed = mix(FAINT, 1.0, span(phase, 0.18, 0.38) - span(phase, 0.86, 0.93));
	float side = span(phase, 0.42, 0.54) - 2.0 * span(phase, 0.54, 0.70) + span(phase, 0.70, 0.80);
	vec2 aimed = BALL + turned(at - BALL, -swing * side);

	float shape = disc(at, BALL, BALL_RADIUS, pixel);
	shape = max(shape, touch(at, PULLED - PULL, phase, 0.10, 0.13, 0.24, TOUCH_END, pixel));
	shape = max(shape, armed * arrow(aimed, pixel));
	shape = max(shape, armed * dashes(aimed, vec2(14.5, 14.5), vec2(23.5, 23.5), 3.0, 3.0, pixel));
	shape = max(shape, pointer_hand(aimed, PULLED - PULL * (1.0 - pulled), pressed, pixel));
	COLOR = vec4(COLOR.rgb, COLOR.a * shape);
}
