// A strip of photos, and what lies on it. Its ends lie deeper than what it lies on, so its place in
// the tree alone decides what it covers (FRONT-06).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

#define STRIP
#include "../paper_sheet.gdshaderinc"

void fragment() {
	vec4 paint = sheet_color(UV, FRAGCOORD.xy);
	if (paint.a < 0.004) {
		discard;
	}
	ALBEDO = paint.rgb / paint.a;
	ALPHA = paint.a;
}
