// The pop on the ball when the drag dot hits it: trapezoids all round the ball, thin towards
// it and wide outside, long and short ones in turn, flat to the screen and drawn over
// whatever stands in front. The shot's direction runs between two of them, so none is in
// the ball's way. ShotHudHitPop sets how long, wide and far they are as the pop runs
// (SHOT-08, ART-04, ARC-13).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;

#include "res://scenes/core/play/shot_hud/shot_hud_part.gdshaderinc"

// How many particles.
uniform int count = 6;
// Width of a particle's side towards the ball, as a share of its outer side.
uniform float inner_share : hint_range(0.0, 1.0) = 0.24;
// Where the ball goes, in the world.
uniform vec3 shot_direction = vec3(1.0, 0.0, 0.0);
// Half the quad's side in metres: how far the pop gets from the ball.
uniform float reach = 0.2;
// From the ball's centre to where a particle starts, in metres.
uniform float start_distance = 0.029;
// A particle's length once it is still, its length and width now, and how far it has flown.
uniform float length_at_rest = 0.02;
uniform float length_now = 0.02;
uniform float width_now = 0.011;
uniform float flown = 0.0;
// Length, width and flight of the long and the short particles, as shares of the above.
uniform float long_share = 1.15;
uniform float short_share = 0.8;

// The fragment's place on the screen, in metres from the ball's centre.
varying vec2 from_centre;
// The shot's direction on the screen, in radians.
varying float shot_angle;

void vertex() {
	from_centre = VERTEX.xy * 2.0 * reach;
	vec2 shot_on_screen = (VIEW_MATRIX * vec4(shot_direction, 0.0)).xy;
	// A shot straight at the camera has no direction on screen: up will do.
	shot_angle = length(shot_on_screen) < 0.001 ? 0.5 * PI : atan(shot_on_screen.y, shot_on_screen.x);
	vec3 centre = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	VERTEX = centre + vec3(from_centre, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = in_front_of_everything(PROJECTION_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	// Which particle's slice of the circle the fragment is in, counted from the shot.
	float slice = TAU / float(count);
	float turn = mod(atan(from_centre.y, from_centre.x) - shot_angle, TAU);
	float index = min(floor(turn / slice), float(count - 1));
	float share = mod(index, 2.0) < 0.5 ? long_share : short_share;
	// The fragment's place along and across that particle, which lies in the slice's middle.
	float off_middle = turn - (index + 0.5) * slice;
	vec2 place = length(from_centre) * vec2(cos(off_middle), sin(off_middle));
	float far_end = start_distance + (length_at_rest + flown) * share;
	float near_end = far_end - length_now * share;
	float along = clamp((place.x - near_end) / max(far_end - near_end, 0.00001), 0.0, 1.0);
	float half_width = 0.5 * width_now * share * mix(inner_share, 1.0, along);
	float to_edge = max(max(near_end - place.x, place.x - far_end), abs(place.y) - half_width);
	// A pixel's size in metres. Not fwidth of the distance: that jumps between two slices.
	float pixel = fwidth(from_centre.x);
	float inside = 1.0 - smoothstep(-pixel, pixel, to_edge);
	ALBEDO = color.rgb;
	ALPHA = color.a * opacity * inside;
}
