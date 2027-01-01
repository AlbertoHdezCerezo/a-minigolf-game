// The direction arrow: a shaft and a head, from the left edge of the quad along its local X.
// A length shorter than the head shrinks the head with it, so the arrow can pop in from
// nothing. ShotHudDirectionArrow sets the parameters (SHOT-05, ARC-13).

// From the arrow's start to its tip.
uniform float arrow_length = 0.1;
uniform float shaft_width = 0.008;
// The head's width and length.
uniform vec2 head_size = vec2(0.03, 0.03);

// Returns how much of the shape covers the fragment at `at`, in metres from the quad's centre.
float direction_arrow(vec2 at) {
	float along = at.x + size.x * 0.5;
	float across = abs(at.y);
	float head_length = min(head_size.y, arrow_length);
	float head_width = head_size.x * head_length / max(head_size.y, 0.0001);
	float head_start = arrow_length - head_length;
	float to_shaft = max(across - shaft_width * 0.5, along - head_start);
	float head_half = head_width * 0.5 * (arrow_length - along) / max(head_length, 0.0001);
	float to_head = max(across - head_half, head_start - along);
	return armed * max(coverage(to_shaft), coverage(to_head));
}
