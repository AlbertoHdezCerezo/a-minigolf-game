// A round thing that went under the water, for the water's mirror (see Water): a ball of
// one unit drawn as big as the thing and where it is, clearer the nearer the surface it
// is. It writes how clearly it shows to the green of the mirror's picture, and the
// surface (water_surface.gdshader) paints it from there, bent by its waves. It is added
// to the picture over everything else in it: the hole upside down never hides it.
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, shadows_disabled, fog_disabled;

// The height of the water, in the hole.
instance uniform float water_height = 0.0;
// How far under the surface a thing is lost from sight, in metres. The material sets it,
// and WaterSinkFeedbackChannel reads it there to know when the thing is gone.
uniform float clear_depth = 0.25;

// How much of its depth a thing seems to have: water makes what is in it look nearer the
// surface than it is.
uniform float seeming_depth : hint_range(0.0, 1.0) = 0.4;

// Where the thing is, in the hole, and its radius, in metres.
instance uniform vec3 moved = vec3(0.0);
instance uniform float size = 0.02;

varying float depth;

void vertex() {
	VERTEX = VERTEX * size + moved;
	depth = water_height - VERTEX.y;
	if (depth > 0.0) {
		VERTEX.y = water_height - depth * seeming_depth;
	}
}

void fragment() {
	// What is still over the water is the thing itself, not what the water shows of it.
	if (depth < 0.0) {
		discard;
	}
	float clear = 1.0 - smoothstep(0.0, clear_depth, depth);
	ALBEDO = vec3(0.0, clear, 0.0);
}
