// The shadow of a sticker on the cover of a notebook (FRONT-06).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#define TURNS
#include "../paper_shadow.gdshaderinc"
