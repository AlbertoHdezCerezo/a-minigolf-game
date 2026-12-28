// Paper that lies on something: its place in the tree decides what it covers, so it leaves no mark in the depth buffer (FRONT-06).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

#include "paper_sheet.gdshaderinc"

void fragment() {
	vec4 paint = sheet_color(UV, FRAGCOORD.xy);
	if (paint.a < 0.004) {
		discard;
	}
	ALBEDO = paint.rgb / paint.a;
	ALPHA = paint.a;
}
