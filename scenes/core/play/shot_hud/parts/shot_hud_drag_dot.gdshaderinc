// The dot under the finger, faint until the shot is armed. ShotHudDragDot sets the
// parameters (SHOT-04, ARC-13).

// Returns how much of the shape covers the fragment at `at`, in metres from the quad's centre.
float drag_dot(vec2 at) {
	return mix(opacity_idle, opacity_armed, armed) * coverage(length(at) - radius);
}
