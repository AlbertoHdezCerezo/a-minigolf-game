// What the pictures of the gesture guide share: a square of 48 units drawn from distances,
// so every edge is sharp on any screen, and the hand, the lines and the rings they are made
// of. Each picture is one quad with a shader of its own, which draws its gesture at `phase`
// of its loop (HUD-03, ARC-19).

// The side of the square a picture is drawn in, in its own units.
const float ICON_UNITS = 48.0;
// How deep a finger goes when it presses the screen.
const float PRESS_DEPTH = 2.4;
// The ring a finger leaves where it touches: its radius, and how small it starts and how
// large it ends.
const float TOUCH_RADIUS = 3.5;
const float TOUCH_START = 0.5;
const float TOUCH_END = 1.7;
// The opacity of a mark that waits its turn.
const float FAINT = 0.15;
// The hand's size, and the turn of the one that points, in radians.
const float HAND_SCALE = 0.84;
const float POINTER_TURN = -0.3578;
// From where a pointing fingertip touches to the hand's own origin.
const vec2 POINTER_ORIGIN = vec2(2.615, 5.748);
// A finger: half its width, and its line from tip to root for the first and the second.
const float FINGER_RADIUS = 2.9;
const vec2 FINGER_TIP = vec2(-0.52, -9.9);
const vec2 FINGER_ROOT = vec2(-0.52, 2.0);
const vec2 SECOND_FINGER = vec2(6.8, 0.0);

// The palm and thumb of the hand that points, and of the hand with two fingers out, as
// outlines in the hand's own units. After the pointing hand of Kenney's Cursor Pack (CC0).
const int POINTER_PALM_POINTS = 42;
const vec2 POINTER_PALM[42] = vec2[42](
	vec2(-3.42, -2.50), vec2(2.38, -2.50), vec2(9.18, -1.60), vec2(10.37, -1.33),
	vec2(11.41, -0.86), vec2(12.28, -0.19), vec2(12.94, 0.68), vec2(13.35, 1.74),
	vec2(13.50, 3.00), vec2(13.50, 7.88), vec2(13.30, 9.41), vec2(12.82, 10.83),
	vec2(12.06, 12.14), vec2(10.92, 13.48), vec2(9.17, 14.82), vec2(7.19, 15.60),
	vec2(4.98, 15.80), vec2(3.47, 15.66), vec2(2.05, 15.27), vec2(0.72, 14.63),
	vec2(-0.38, 13.74), vec2(-1.43, 12.71), vec2(-2.44, 11.53), vec2(-3.27, 10.61),
	vec2(-4.21, 9.80), vec2(-5.26, 9.08), vec2(-7.73, 8.11), vec2(-8.54, 7.81),
	vec2(-9.21, 7.31), vec2(-9.73, 6.61), vec2(-10.15, 5.76), vec2(-10.32, 4.88),
	vec2(-10.24, 3.97), vec2(-9.90, 3.11), vec2(-9.36, 2.40), vec2(-8.64, 1.84),
	vec2(-7.88, 1.49), vec2(-7.08, 1.36), vec2(-6.25, 1.45), vec2(-5.29, 1.74),
	vec2(-4.36, 2.09), vec2(-3.44, 2.50)
);
const int PINCH_PALM_POINTS = 49;
const vec2 PINCH_PALM[49] = vec2[49](
	vec2(-3.42, -1.92), vec2(1.14, -1.92), vec2(1.53, -1.28), vec2(2.15, -0.85),
	vec2(2.88, -0.70), vec2(3.61, -0.85), vec2(4.23, -1.28), vec2(4.62, -1.92),
	vec2(9.18, -1.92), vec2(9.18, -1.60), vec2(10.38, -1.45), vec2(11.42, -1.03),
	vec2(12.29, -0.35), vec2(12.94, 0.56), vec2(13.36, 1.69), vec2(13.50, 3.00),
	vec2(13.50, 7.88), vec2(13.30, 9.41), vec2(12.82, 10.83), vec2(12.06, 12.14),
	vec2(10.92, 13.48), vec2(9.17, 14.82), vec2(7.19, 15.60), vec2(4.98, 15.80),
	vec2(3.47, 15.66), vec2(2.05, 15.27), vec2(0.72, 14.63), vec2(-0.38, 13.74),
	vec2(-1.43, 12.71), vec2(-2.44, 11.53), vec2(-3.27, 10.61), vec2(-4.21, 9.80),
	vec2(-5.26, 9.08), vec2(-7.73, 8.11), vec2(-8.54, 7.81), vec2(-9.21, 7.31),
	vec2(-9.73, 6.61), vec2(-10.15, 5.76), vec2(-10.32, 4.88), vec2(-10.24, 3.97),
	vec2(-9.90, 3.11), vec2(-9.36, 2.40), vec2(-8.64, 1.84), vec2(-7.88, 1.49),
	vec2(-7.08, 1.36), vec2(-6.25, 1.45), vec2(-5.29, 1.74), vec2(-4.36, 2.09),
	vec2(-3.44, 2.50)
);

// Where the loop is: 0 at its start, 1 at its end.
uniform float phase : hint_range(0.0, 1.0) = 0.0;
// Width of the lines, in the picture's units.
uniform float line_width = 1.8;

// Returns how far `time` is between `from` and `to`, 0 to 1, starting and ending gently.
float span(float time, float from, float to) {
	return smoothstep(from, to, time);
}

// The same at an even pace, for what fades.
float fade(float time, float from, float to) {
	return clamp((time - from) / (to - from), 0.0, 1.0);
}

// Returns `point` turned by `angle` radians, clockwise on the screen.
vec2 turned(vec2 point, float angle) {
	return vec2(
		cos(angle) * point.x - sin(angle) * point.y, sin(angle) * point.x + cos(angle) * point.y
	);
}

// Returns the size of a screen pixel in the picture's units. Called from fragment().
#define ICON_PIXEL max(fwidth(UV.y) * ICON_UNITS, 0.0001)

// Returns how much of a pixel is inside a shape, from its distance to the edge: negative
// inside.
float covered(float edge_distance, float pixel) {
	return clamp(0.5 - edge_distance / pixel, 0.0, 1.0);
}

float segment_distance(vec2 at, vec2 from, vec2 to) {
	vec2 along = to - from;
	vec2 offset = at - from;
	return length(offset - along * clamp(dot(offset, along) / dot(along, along), 0.0, 1.0));
}

// A line with round ends.
float line(vec2 at, vec2 from, vec2 to, float pixel) {
	return covered(segment_distance(at, from, to) - line_width * 0.5, pixel);
}

float disc(vec2 at, vec2 centre, float radius, float pixel) {
	return covered(length(at - centre) - radius, pixel);
}

float ring(vec2 at, vec2 centre, float radius, float pixel) {
	return covered(abs(length(at - centre) - radius) - line_width * 0.5, pixel);
}

// The ring a finger leaves at `centre`: it comes at `from`, is whole at `whole`, and has
// grown to `reach` times its size and faded by `to`.
float touch(vec2 at, vec2 centre, float time, float from, float whole, float to, float reach, float pixel) {
	float coming = fade(time, from, whole);
	float going = fade(time, whole, to);
	float size = mix(TOUCH_START, 1.0, coming) + (reach - 1.0) * (1.0 - (1.0 - going) * (1.0 - going));
	return ring(at, centre, TOUCH_RADIUS * size, pixel) * coming * (1.0 - going);
}

// A dashed line with round ends, from `from` to `to`.
float dashes(vec2 at, vec2 from, vec2 to, float dash, float gap, float pixel) {
	vec2 along = normalize(to - from);
	float reach = length(to - from);
	float travelled = clamp(dot(at - from, along), 0.0, reach);
	float start = floor(travelled / (dash + gap)) * (dash + gap);
	vec2 dash_from = from + along * start;
	vec2 dash_to = from + along * min(start + dash, reach);
	return line(at, dash_from, dash_to, pixel);
}

// The arrow that says where the ball goes: up and to the left of it.
float arrow(vec2 at, float pixel) {
	float shape = line(at, vec2(9.5, 9.5), vec2(3.0, 3.0), pixel);
	shape = max(shape, line(at, vec2(3.0, 8.0), vec2(3.0, 3.0), pixel));
	return max(shape, line(at, vec2(3.0, 3.0), vec2(8.0, 3.0), pixel));
}

// One edge of an outline: keeps the nearest distance and counts the crossings.
void outline_edge(vec2 at, vec2 from, vec2 to, inout float nearest, inout float side) {
	vec2 edge = from - to;
	vec2 offset = at - to;
	vec2 away = offset - edge * clamp(dot(offset, edge) / dot(edge, edge), 0.0, 1.0);
	nearest = min(nearest, dot(away, away));
	bvec3 crossing = bvec3(at.y >= to.y, at.y < from.y, edge.x * offset.y > edge.y * offset.x);
	if (all(crossing) || all(not(crossing))) {
		side = -side;
	}
}

float pointer_palm_distance(vec2 at) {
	float nearest = dot(at - POINTER_PALM[0], at - POINTER_PALM[0]);
	float side = 1.0;
	for (int point = 0; point < POINTER_PALM_POINTS; point++) {
		int before = (point + POINTER_PALM_POINTS - 1) % POINTER_PALM_POINTS;
		outline_edge(at, POINTER_PALM[before], POINTER_PALM[point], nearest, side);
	}
	return side * sqrt(nearest);
}

float pinch_palm_distance(vec2 at) {
	float nearest = dot(at - PINCH_PALM[0], at - PINCH_PALM[0]);
	float side = 1.0;
	for (int point = 0; point < PINCH_PALM_POINTS; point++) {
		int before = (point + PINCH_PALM_POINTS - 1) % PINCH_PALM_POINTS;
		outline_edge(at, PINCH_PALM[before], PINCH_PALM[point], nearest, side);
	}
	return side * sqrt(nearest);
}

// The distance to a finger, in the hand's units, pushed `pressed` of the way into the palm.
float finger_distance(vec2 at, float pressed) {
	vec2 slid = at - vec2(0.0, PRESS_DEPTH * pressed);
	return segment_distance(slid, FINGER_TIP, FINGER_ROOT) - FINGER_RADIUS;
}

// The hand that points, its fingertip on `tip`, the finger `pressed` of the way down. Palm
// and finger are one shape, so the hand fades as one.
float pointer_hand(vec2 at, vec2 tip, float pressed, float pixel) {
	vec2 in_hand = turned(at - tip - POINTER_ORIGIN, -POINTER_TURN) / HAND_SCALE;
	float edge = min(pointer_palm_distance(in_hand), finger_distance(in_hand, pressed));
	return covered(edge * HAND_SCALE, pixel);
}

// The hand with two fingers out, its origin at `origin`: the fingers `pressed` of the way
// down and spread by `spread` radians each.
float pinch_hand(vec2 at, vec2 origin, float pressed, float spread, float pixel) {
	vec2 in_hand = (at - origin) / HAND_SCALE;
	vec2 first = FINGER_ROOT + turned(in_hand - FINGER_ROOT, spread);
	vec2 second_root = FINGER_ROOT + SECOND_FINGER;
	vec2 second = FINGER_ROOT + turned(in_hand - second_root, -spread);
	float edge = pinch_palm_distance(in_hand);
	edge = min(edge, finger_distance(first, pressed));
	edge = min(edge, finger_distance(second, pressed));
	return covered(edge * HAND_SCALE, pixel);
}
