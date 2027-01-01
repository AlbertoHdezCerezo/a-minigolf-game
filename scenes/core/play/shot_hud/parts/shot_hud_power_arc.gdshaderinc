// The power arc: a thick stroke along the cancel circle that starts at the arrow's base, on
// the quad's local X, and runs clockwise seen from above. Its start is cut flat along the
// arrow's far side, so arrow and arc read as one shape; its growing tip is round.
// ShotHudPowerArc sets the parameters (SHOT-06, ARC-13).

// A sweep this close to a full turn is drawn as a closed ring.
const float FULL_TURN_MARGIN = 0.001;

// How far the arc runs, in radians: 0 to a full turn.
uniform float sweep = 0.0;
// How far back from the arrow's centre line the flat start lies: half the arrow's shaft.
uniform float start_inset = 0.004;

// Returns how much of the shape covers the fragment at `at`, in metres from the quad's centre.
float power_arc(vec2 at) {
	float in_band = coverage(abs(length(at) - radius) - width * 0.5);
	float angle = mod(atan(at.y, at.x) + TAU, TAU);
	float swept = step(angle, sweep);
	// The strip between the arrow's centre line and its far side, on the arrow's side only.
	float start = step(0.0, at.x) * step(at.y, 0.0) * coverage(-at.y - start_inset);
	vec2 tip = radius * vec2(cos(sweep), sin(sweep));
	float round_tip = coverage(distance(at, tip) - width * 0.5);
	float stroke = max(in_band * max(swept, start), round_tip);
	if (sweep >= TAU - FULL_TURN_MARGIN) {
		stroke = in_band;
	}
	return armed * stroke * step(FULL_TURN_MARGIN, sweep);
}
