// Dashes along a line, for any shader that draws one (SHOT-04, ARC-02).

// Returns 1 on a dash and 0 in a gap, `along` metres down a line of square dashes
// `dash_length` long with `gap_length` between them. Move `along` over time to make them flow.
float dashes(float along, float dash_length, float gap_length) {
	float period = max(dash_length + gap_length, 0.0001);
	float in_period = mod(along, period);
	float edge = fwidth(along);
	// Smooth both ends of the dash over a pixel.
	return smoothstep(0.0, edge, in_period) * (1.0 - smoothstep(dash_length - edge, dash_length, in_period));
}
