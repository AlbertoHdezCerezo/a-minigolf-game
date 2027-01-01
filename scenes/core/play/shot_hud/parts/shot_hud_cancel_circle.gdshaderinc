// The cancel circle: a thin ring at the cancel distance, faint until the shot is armed. When
// the pull crosses it, a wave starts where it crossed, runs round the ring and dies away.
// ShotHudCancelCircle sets the parameters (SHOT-04, ARC-13).

uniform float wave_height = 0.005;
uniform float wave_ripples = 5.0;
uniform float wave_travel = 1.75;
// How fast the wave weakens away from where the pull crossed, per radian.
uniform float wave_falloff = 0.5;
// Where on the ring the pull crossed, as an angle on the quad.
uniform float wave_angle = 0.0;
// 0 as the wave starts, 1 once it has died away.
uniform float wave_progress : hint_range(0.0, 1.0) = 1.0;

// Returns how much of the shape covers the fragment at `at`, in metres from the quad's centre.
float cancel_circle(vec2 at) {
	float angle = atan(at.y, at.x);
	float from_crossing = abs(atan(sin(angle - wave_angle), cos(angle - wave_angle)));
	float strength = (1.0 - wave_progress) * (1.0 - wave_progress);
	float wave = wave_height * strength * exp(-from_crossing * wave_falloff)
			* cos(from_crossing * wave_ripples - wave_progress * wave_travel * TAU);
	float to_ring = abs(length(at) - radius - wave) - width * 0.5;
	return mix(opacity_idle, opacity_armed, armed) * coverage(to_ring);
}
