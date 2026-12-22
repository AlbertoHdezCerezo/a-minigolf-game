// The cancel circle: a thin ring at the cancel distance, faint until the shot is armed. When
// the pull crosses it, a wave starts where it crossed, runs round the ring and dies away.
// ShotHudCancelCircle sets the parameters (SHOT-04, ARC-13).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

#include "res://scenes/core/shot_hud/shot_hud_part.gdshaderinc"

uniform float radius = 0.08;
uniform float width = 0.004;
uniform float opacity_idle : hint_range(0.0, 1.0) = 0.4;
uniform float opacity_armed : hint_range(0.0, 1.0) = 1.0;
uniform float wave_height = 0.005;
uniform float wave_ripples = 5.0;
uniform float wave_travel = 1.75;
// How fast the wave weakens away from where the pull crossed, per radian.
uniform float wave_falloff = 0.5;
// Where on the ring the pull crossed, as an angle on the quad.
uniform float wave_angle = 0.0;
// 0 as the wave starts, 1 once it has died away.
uniform float wave_progress : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	POSITION = in_front_of_everything(
			PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), IN_SHADOW_PASS);
}

void fragment() {
	vec2 at = plane_position(UV);
	float angle = atan(at.y, at.x);
	float from_crossing = abs(atan(sin(angle - wave_angle), cos(angle - wave_angle)));
	float strength = (1.0 - wave_progress) * (1.0 - wave_progress);
	float wave = wave_height * strength * exp(-from_crossing * wave_falloff)
			* cos(from_crossing * wave_ripples - wave_progress * wave_travel * TAU);
	float to_ring = abs(length(at) - radius - wave) - width * 0.5;
	ALBEDO = color.rgb;
	ALPHA = drawn_alpha(
			color.a * opacity * mix(opacity_idle, opacity_armed, armed) * coverage(to_ring),
			IN_SHADOW_PASS);
}
