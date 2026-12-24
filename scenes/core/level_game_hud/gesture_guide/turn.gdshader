// Double-tap and drag to turn: the finger taps twice, stays down and slides to one side and
// the other, and the hole, a slab with its flag, turns with it (HUD-03, SCN-04).
shader_type canvas_item;

#include "gesture_icon.gdshaderinc"

// The hole: where its centre is drawn, the size of one of its units, half its length, half
// its width and half its thickness, and where its flag stands and how tall it is.
const vec2 HOLE = vec2(24.0, 12.0);
const float HOLE_UNIT = 7.5;
const vec3 SLAB = vec3(1.15, 0.42, 0.6);
const float FLAG_AT = 0.7;
const float FLAG_HEIGHT = 1.2;
// How a unit to the side shows on screen, seen from above and from a corner.
const vec2 SIDEWAYS = vec2(0.866, 0.5);
// Where the finger taps, how far it slides to each side, and how far that turns the hole,
// in radians.
const vec2 TAP = vec2(24.0, 28.8);
const float SLIDE = 8.0;
const float TURN = 1.2;
// The second tap's ring grows less than the one that stays down.
const float TAP_END = 1.5;
const float TRACK_OPACITY = 0.45;

// Returns where a point of the hole, turned by `angle`, is drawn.
vec2 drawn(vec3 point, float angle) {
	vec2 ground = turned(point.xz, angle);
	return HOLE + vec2((ground.x - ground.y) * SIDEWAYS.x, (ground.x + ground.y) * SIDEWAYS.y - point.y) * HOLE_UNIT;
}

// One side of the slab, facing `facing`: drawn only when it faces the viewer.
float slab_side(vec2 at, vec2 facing, float angle, float pixel) {
	vec2 seen = turned(facing, angle);
	if (seen.x + seen.y <= 0.02) {
		return 0.0;
	}
	vec2 along = vec2(facing.y, facing.x) * SLAB.xz;
	vec2 middle = facing * SLAB.xz;
	vec2 top_from = drawn(vec3(middle.x - along.x, SLAB.y, middle.y - along.y), angle);
	vec2 top_to = drawn(vec3(middle.x + along.x, SLAB.y, middle.y + along.y), angle);
	vec2 drop = vec2(0.0, 2.0 * SLAB.y * HOLE_UNIT);
	float shape = line(at, top_from, top_from + drop, pixel);
	shape = max(shape, line(at, top_to, top_to + drop, pixel));
	return max(shape, line(at, top_from + drop, top_to + drop, pixel));
}

float hole(vec2 at, float angle, float pixel) {
	vec2 near_left = drawn(vec3(-SLAB.x, SLAB.y, -SLAB.z), angle);
	vec2 near_right = drawn(vec3(SLAB.x, SLAB.y, -SLAB.z), angle);
	vec2 far_right = drawn(vec3(SLAB.x, SLAB.y, SLAB.z), angle);
	vec2 far_left = drawn(vec3(-SLAB.x, SLAB.y, SLAB.z), angle);
	float shape = line(at, near_left, near_right, pixel);
	shape = max(shape, line(at, near_right, far_right, pixel));
	shape = max(shape, line(at, far_right, far_left, pixel));
	shape = max(shape, line(at, far_left, near_left, pixel));
	shape = max(shape, slab_side(at, vec2(1.0, 0.0), angle, pixel));
	shape = max(shape, slab_side(at, vec2(-1.0, 0.0), angle, pixel));
	shape = max(shape, slab_side(at, vec2(0.0, 1.0), angle, pixel));
	shape = max(shape, slab_side(at, vec2(0.0, -1.0), angle, pixel));
	vec2 foot = drawn(vec3(FLAG_AT, SLAB.y, 0.0), angle);
	vec2 top = drawn(vec3(FLAG_AT, SLAB.y + FLAG_HEIGHT, 0.0), angle);
	shape = max(shape, line(at, foot, top, pixel));
	shape = max(shape, line(at, top, top + vec2(4.0, 1.5), pixel));
	return max(shape, line(at, top + vec2(4.0, 1.5), top + vec2(0.0, 3.0), pixel));
}

// The line the finger slides along, with an arrowhead at each end.
float track(vec2 at, float pixel) {
	vec2 left = TAP - vec2(10.0, 0.0);
	vec2 right = TAP + vec2(10.0, 0.0);
	float shape = line(at, left, right, pixel);
	shape = max(shape, line(at, left, left + vec2(3.0, -2.5), pixel));
	shape = max(shape, line(at, left, left + vec2(3.0, 2.5), pixel));
	shape = max(shape, line(at, right, right + vec2(-3.0, -2.5), pixel));
	return max(shape, line(at, right, right + vec2(-3.0, 2.5), pixel));
}

void fragment() {
	float pixel = ICON_PIXEL;
	vec2 at = UV * ICON_UNITS;
	float pressed = span(phase, 0.02, 0.06) - span(phase, 0.06, 0.095);
	pressed += span(phase, 0.095, 0.13) - span(phase, 0.86, 0.93);
	float slid = span(phase, 0.22, 0.38) - 2.0 * span(phase, 0.38, 0.60) + span(phase, 0.60, 0.76);
	vec2 finger = TAP + vec2(SLIDE * slid, 0.0);
	float shown = fade(phase, 0.18, 0.24) - fade(phase, 0.78, 0.86);

	float shape = hole(at, TURN * slid, pixel);
	shape = max(shape, TRACK_OPACITY * shown * track(at, pixel));
	shape = max(shape, touch(at, finger, phase, 0.04, 0.06, 0.105, TAP_END, pixel));
	shape = max(shape, touch(at, finger, phase, 0.11, 0.13, 0.24, TOUCH_END, pixel));
	shape = max(shape, pointer_hand(at, finger, pressed, pixel));
	COLOR = vec4(COLOR.rgb, COLOR.a * shape);
}
