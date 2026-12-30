// Pinch to zoom: two fingers go down and spread, and a box grows; they close, and it
// shrinks (HUD-03, SCN-08).
shader_type canvas_item;

#include "gesture_icon.gdshaderinc"

// The box: its centre, how far its corners are from it, and its size before the pinch.
const vec2 BOX = vec2(24.0, 11.0);
const vec2 BOX_CORNER = vec2(6.0, 3.5);
const float BOX_HEIGHT = 7.0;
const float BOX_SMALL = 0.55;
// Where the hand is, where its two fingers touch, and how far each spreads, in radians.
const vec2 HAND = vec2(21.581, 30.652);
const vec2 FIRST_TOUCH = vec2(21.144, 24.352);
const vec2 SECOND_TOUCH = vec2(26.856, 24.352);
const float SPREAD = 0.349;

float box(vec2 at, float size, float pixel) {
	vec2 from_centre = (at - BOX) / size;
	// The box is the same on both sides: one half is drawn, and mirrored.
	vec2 half_box = vec2(abs(from_centre.x), from_centre.y);
	vec2 top = vec2(0.0, -BOX_HEIGHT);
	vec2 corner = vec2(BOX_CORNER.x, -BOX_CORNER.y);
	vec2 low_corner = vec2(BOX_CORNER.x, BOX_CORNER.y);
	vec2 bottom = vec2(0.0, BOX_HEIGHT);
	float nearest = segment_distance(half_box, top, corner);
	nearest = min(nearest, segment_distance(half_box, corner, low_corner));
	nearest = min(nearest, segment_distance(half_box, low_corner, bottom));
	nearest = min(nearest, segment_distance(half_box, vec2(0.0), bottom));
	nearest = min(nearest, segment_distance(half_box, vec2(0.0), corner));
	// The line keeps its width whatever the size of the box.
	return covered(nearest * size - line_width * 0.5, pixel);
}

void fragment() {
	float pixel = ICON_PIXEL;
	vec2 at = UV * ICON_UNITS;
	float pressed = span(phase, 0.06, 0.13) - span(phase, 0.86, 0.93);
	float spread = span(phase, 0.20, 0.46) - span(phase, 0.56, 0.80);

	float shape = box(at, mix(BOX_SMALL, 1.0, spread), pixel);
	shape = max(shape, touch(at, FIRST_TOUCH, phase, 0.10, 0.13, 0.24, TOUCH_END, pixel));
	shape = max(shape, touch(at, SECOND_TOUCH, phase, 0.10, 0.13, 0.24, TOUCH_END, pixel));
	shape = max(shape, pinch_hand(at, HAND, pressed, SPREAD * spread, pixel));
	COLOR = vec4(COLOR.rgb, COLOR.a * shape);
}
