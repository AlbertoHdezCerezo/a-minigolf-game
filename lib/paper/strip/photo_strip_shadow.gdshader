// The shadow of a strip of photos, or of what lies on it (FRONT-06).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

#define STRIP
#include "../paper_shadow.gdshaderinc"
