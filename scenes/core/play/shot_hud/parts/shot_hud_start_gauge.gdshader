// The start gauge, where the finger went down, flat to the screen: a filled circle and its
// ring at the cancel distance, a ripple from it when the pull crosses it, a ring of dots at the max-power
// distance that turns solid and pulses at full power, and a dot at the centre.
// ShotHudStartGauge sets the parameters (SHOT-09, ARC-13).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;

#include "res://scenes/core/play/shot_hud/shot_hud_part.gdshaderinc"

uniform float cancel_radius = 0.06;
uniform float max_power_radius = 0.28;
uniform float area_opacity : hint_range(0.0, 1.0) = 0.22;
uniform float ring_width = 0.006;
uniform float ring_opacity_idle : hint_range(0.0, 1.0) = 0.75;
uniform float ring_opacity_armed : hint_range(0.0, 1.0) = 0.35;
// How far the ripple runs from the cancel area, and the pulse from the outer ring.
uniform float ripple_travel = 0.04;
// 1 runs the ripple outwards, -1 inwards.
uniform float ripple_direction = 1.0;
// 0 as the ripple starts, 1 once it is gone.
uniform float ripple_progress : hint_range(0.0, 1.0) = 1.0;
uniform float power_ring_width = 0.005;
uniform float power_dot_spacing = 0.02;
uniform float power_ring_opacity : hint_range(0.0, 1.0) = 0.4;
uniform float power_ring_opacity_full : hint_range(0.0, 1.0) = 0.9;
// 0 below full power, the ring is dotted; 1 at full power, it is solid.
uniform float full : hint_range(0.0, 1.0) = 0.0;
// 0 as the pulse starts, 1 once it is gone.
uniform float pulse_progress : hint_range(0.0, 1.0) = 1.0;
uniform float dot_radius = 0.008;

void vertex() {
	// The quad faces the camera wherever the view is turned: its circles stay round.
	vec3 centre = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	VERTEX = centre + vec3(VERTEX.x * size.x, -VERTEX.z * size.y, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = in_front_of_everything(PROJECTION_MATRIX * vec4(VERTEX, 1.0));
}

// Returns how much of the pixel a ring `width` wide at `radius` covers, `from_centre` away.
float ring(float from_centre, float radius, float width) {
	return coverage(abs(from_centre - radius) - width * 0.5);
}

void fragment() {
	vec2 at = plane_position(UV);
	float from_centre = length(at);

	float shape = area_opacity * (1.0 - armed) * coverage(from_centre - cancel_radius);
	shape = max(shape, mix(ring_opacity_idle, ring_opacity_armed, armed)
			* ring(from_centre, cancel_radius, ring_width));
	shape = max(shape, ring_opacity_idle * coverage(from_centre - dot_radius));

	// Fast at first, then slow, thinning and fading on its way.
	float ripple_left = 1.0 - ripple_progress;
	float ripple_at = cancel_radius + ripple_direction * ripple_travel
			* (1.0 - ripple_left * ripple_left * ripple_left);
	shape = max(shape, ring_opacity_idle * ripple_left
			* ring(from_centre, max(ripple_at, 0.0), ring_width * ripple_left));

	// A whole number of round dots, spread evenly round the outer ring.
	float dots = max(round(TAU * max_power_radius / max(power_dot_spacing, 0.0001)), 1.0);
	float along = (fract(atan(at.y, at.x) / TAU * dots) - 0.5) * TAU * max_power_radius / dots;
	float dotted = coverage(
			length(vec2(along, from_centre - max_power_radius)) - power_ring_width * 0.5);
	float solid = ring(from_centre, max_power_radius, power_ring_width);
	shape = max(shape, mix(power_ring_opacity, power_ring_opacity_full, full)
			* mix(dotted, solid, full));

	float pulse_left = 1.0 - pulse_progress;
	shape = max(shape, power_ring_opacity_full * pulse_left * ring(
			from_centre, max_power_radius + ripple_travel * pulse_progress,
			power_ring_width * pulse_left));

	ALBEDO = color.rgb;
	ALPHA = color.a * opacity * shape;
}
