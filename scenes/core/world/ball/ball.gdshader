// The ball: flat, in its own colour, with no tone, light or shadow on it, so it always reads
// clearly (SCN-07, ART-01). It still casts its shadow on the floor. Its ready pulse swells it
// here, from the ground up, so its shadow swells with it and the body's mesh is never moved
// (BALL-09, ART-03). Under the fog it fades into the sky like the rest of the hole (SCN-06).
shader_type spatial;
render_mode unshaded, world_vertex_coords;

#include "res://scenes/core/world/biome/painted_light.gdshaderinc"

// The ball's colour, from BallConfig: the ball carries its own, not the biome's.
instance uniform vec4 color : source_color = vec4(1.0);

// The ball's size as a share of its own, and how far it is lifted so it still stands on the
// ground, in metres. Set by the ball's ready pulse while the ball pops.
instance uniform float pop_size = 1.0;
instance uniform float pop_lift = 0.0;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	VERTEX = centre + (VERTEX - centre) * pop_size + vec3(0.0, pop_lift, 0.0);
}

void fragment() {
	float world_height = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	ALBEDO = into_fog(color.rgb, fog_amount(world_height), SCREEN_UV, VIEWPORT_SIZE);
}
