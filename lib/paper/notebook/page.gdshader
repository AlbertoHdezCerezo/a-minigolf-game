// The page on top of a notebook, under its cover (FRONT-06).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;

#define WIRED
#define COVERED
#include "../paper_sheet.gdshaderinc"

void fragment() {
	vec4 paint = sheet_color(UV, FRAGCOORD.xy);
	ALBEDO = paint.rgb / max(paint.a, 0.004);
	ALPHA = paint.a;
}
