// The shadow of a sheet, on what lies under it: a flat, tinted box, with no shadow map. At
// each point it falls as far as the sheet stands high there, so it hugs an edge that is stuck
// down and runs away under a corner that peels. A thing that hangs over the sheet's edge
// throws its own in the same go, so the two never darken each other (FRONT-06).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "paper_shadow.gdshaderinc"
