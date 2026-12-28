// The wire and the pens: plain colours on flat faces, in the light of the paper (FRONT-06).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled;

#include "../paper.gdshaderinc"

varying vec3 facing;

void vertex() {
	facing = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	ALBEDO = COLOR.rgb * paper_light(normalize(facing));
	// In the pass of the rest of the paper, whose order is that of the tree.
	ALPHA = 1.0;
}
