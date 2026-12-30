// Let go to shoot: the finger, pulled back and pressed, lifts, and the ball flies off along
// the arrow. The hand fades away and comes back for the next loop (HUD-03, SHOT-01).
shader_type canvas_item;

#include "gesture_icon.gdshaderinc"

const vec2 BALL = vec2(12.0, 12.0);
const float BALL_RADIUS = 3.0;
const vec2 PULLED = vec2(25.0, 25.0);
// How far the ball flies before it is gone.
const vec2 FLIGHT = vec2(-11.0, -11.0);
// Where in the loop the picture starts, so the finger is seen pressed before it lifts.
const float LOOP_START = 0.48;

void fragment() {
	float pixel = ICON_PIXEL;
	vec2 at = UV * ICON_UNITS;
	float time = fract(phase + LOOP_START);
	float pressed = 1.0 - span(time, 0.34, 0.41) + span(time, 0.84, 0.85);
	float back = fade(time, 0.90, 0.98);
	float hand = 1.0 - fade(time, 0.72, 0.80) + back;
	float aim_line = 1.0 - fade(time, 0.34, 0.40) + back;
	float armed = mix(FAINT, 1.0, 1.0 - fade(time, 0.44, 0.62) + back);
	float flown = fade(time, 0.38, 0.62);
	flown *= flown;
	vec2 ball = BALL + FLIGHT * flown * step(time, 0.895);

	float shape = armed * arrow(at, pixel);
	shape = max(shape, aim_line * dashes(at, vec2(14.5, 14.5), vec2(23.5, 23.5), 3.0, 3.0, pixel));
	shape = max(shape, (1.0 - flown + back) * disc(at, ball, BALL_RADIUS, pixel));
	shape = max(shape, touch(at, PULLED, time, 0.34, 0.37, 0.48, TOUCH_END, pixel));
	shape = max(shape, hand * pointer_hand(at, PULLED, pressed, pixel));
	COLOR = vec4(COLOR.rgb, COLOR.a * shape);
}
