// The echo of the ball's ready pulse: a disc, flat to the screen and centred on the ball,
// clear at the ball and brightening to its colour at its edge, drawn over whatever stands in
// front of it. In the fog it is as faint as the ball (SCN-06). Its feedback channel sets its
// radius and how solid it is as the cue runs (BALL-09, ART-03).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;

#include "res://scenes/core/world/biome/painted_light.gdshaderinc"

// Where the echo is drawn in the camera's depth, as a share of the way from the far plane (0)
// to the near plane (1): right in front of the camera, as the shot HUD is.
const float FRONT_DEPTH = 0.999;
// The quad is this much wider than the disc, so its smooth edge is never cut.
const float EDGE_ROOM = 1.1;

// Set per ball by its feedback channel: one material serves every ball.
instance uniform vec4 color : source_color = vec4(1.0);
instance uniform float opacity : hint_range(0.0, 1.0) = 0.0;
// The disc's radius in metres.
instance uniform float radius = 0.05;
// Where the disc is at its clearest, in metres from the centre: the ball's edge.
instance uniform float clear_radius = 0.021;
// How clear the disc is there: 0 is an even fill, 1 is fully clear.
instance uniform float gradient : hint_range(0.0, 1.0) = 1.0;

// The fragment's place on the screen, in metres from the ball's centre.
varying vec2 from_centre;
// How much of the disc the fog leaves.
varying float out_of_the_fog;

void vertex() {
	from_centre = VERTEX.xy * 2.0 * radius * EDGE_ROOM;
	vec3 centre = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	VERTEX = centre + vec3(from_centre, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	out_of_the_fog = 1.0 - fog_amount(MODEL_MATRIX[3].y);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = POSITION.w * FRONT_DEPTH;
}

void fragment() {
	float to_edge = length(from_centre) - radius;
	float edge = fwidth(to_edge);
	ALBEDO = color.rgb;
	float from_ball = length(from_centre) - clear_radius;
	float towards_edge = clamp(from_ball / max(radius - clear_radius, 0.0001), 0.0, 1.0);
	float fill = mix(1.0, towards_edge, gradient);
	ALPHA = color.a * opacity * out_of_the_fog * fill * (1.0 - smoothstep(-edge, edge, to_edge));
}
