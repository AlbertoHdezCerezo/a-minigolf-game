// A sticker on the cover of a notebook (FRONT-06).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

#define TURNS
#include "../paper_sheet.gdshaderinc"

void fragment() {
	vec4 paint = sheet_color(UV, FRAGCOORD.xy);
	ALBEDO = paint.rgb / max(paint.a, 0.004);
	ALPHA = paint.a;
}
