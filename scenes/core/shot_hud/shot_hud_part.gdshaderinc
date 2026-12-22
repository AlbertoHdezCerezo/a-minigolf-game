// What every part of the shot HUD shares: its colour, the HUD's fade, how armed the shot is
// and the size of the part's quad. The parts are drawn over everything, so the HUD is whole
// whatever stands in front of it, and still cast their shadows. ShotHudPart sets them (SHOT-04 to SHOT-07, ARC-13).

// The part's colour.
uniform vec4 color : source_color = vec4(1.0);
// The HUD's fade: 0 hidden, 1 shown.
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
// 0 while a release would cancel the shot, 1 once it would shoot, blended in between.
uniform float armed : hint_range(0.0, 1.0) = 0.0;
// The quad's size in metres.
uniform vec2 size = vec2(1.0);

// Returns the fragment's place on the quad in metres from its centre: x along the quad's
// local X, y along its local Z.
vec2 plane_position(vec2 uv) {
	return (uv - vec2(0.5)) * size;
}

// Returns how much of the pixel a shape covers, from the distance to its edge in metres:
// negative inside. Smooth over one pixel, so the shape is crisp at any size.
float coverage(float distance_to_edge) {
	float edge = fwidth(distance_to_edge);
	return 1.0 - smoothstep(-edge, edge, distance_to_edge);
}

// A part casts a shadow only where it is at least this opaque: a faint or fading part
// casts none.
const float SHADOW_OPACITY = 0.9;

// A shadow covers every shadow-map texel the shape touches by at least this share. Low, so
// a thin line casts an even, unbroken shadow instead of one that comes and goes.
const float SHADOW_COVERAGE = 0.05;

// Returns the alpha to draw with, for a part `how_opaque` it is now and the `shape_coverage`
// of the pixel. In the shadow pass it is all or nothing: the whole shape while the part is
// opaque enough to cast a shadow, with a hard edge.
float drawn_alpha(float how_opaque, float shape_coverage, bool in_shadow_pass) {
	if (in_shadow_pass) {
		return step(SHADOW_OPACITY, how_opaque) * step(SHADOW_COVERAGE, shape_coverage);
	}
	return how_opaque * shape_coverage;
}

// Where the HUD is drawn in the camera's depth, as a share of the way from the far plane (0)
// to the near plane (1): right in front of the camera.
const float FRONT_DEPTH = 0.999;

// Returns `clip_position` moved right in front of the camera without moving on the screen,
// so the part is drawn over whatever stands in front of it. The shadow pass leaves it where
// it is: its shadow falls from its real place. A shader without a depth test would also
// draw over everything, but casts no shadow.
vec4 in_front_of_everything(vec4 clip_position, bool in_shadow_pass) {
	if (!in_shadow_pass) {
		clip_position.z = clip_position.w * FRONT_DEPTH;
	}
	return clip_position;
}
