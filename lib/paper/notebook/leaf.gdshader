// A loose leaf over the page of a notebook, which turns over the wire as its cover does (FRONT-06).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;

#define TURNS
#define WIRED
#define TONED
#include "../paper_sheet.gdshaderinc"

void fragment() {
	vec4 paint = sheet_color(UV, FRAGCOORD.xy);
	ALBEDO = paint.rgb / max(paint.a, 0.004);
	ALPHA = paint.a;
}
