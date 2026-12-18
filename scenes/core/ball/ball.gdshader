// The ball: flat, in its own colour, with no tone, light or shadow on it, so it always reads
// clearly (SCN-07, ART-01). It still casts its shadow on the floor.
shader_type spatial;
render_mode unshaded;

// The ball's colour, from BallConfig: the ball carries its own, not the biome's.
instance uniform vec4 color : source_color = vec4(1.0);

void fragment() {
	ALBEDO = color.rgb;
}
