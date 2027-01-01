// Greys out what is not on the layer of the hole being looked at, so the tiles of that layer
// stand out. Include it in a surface of the hole, which says what layers it stands on:
//
//   if (is_out_of_focus(lowest, highest)) {
//       color = muted(color);
//   }
//
// HoleBuild.focus_layer() says which layer that is. EDIT-05.

// The layer in focus. Below 0 there is none, and the whole hole shows in its colours. A float:
// in the Compatibility renderer, an int of an instance does not reach a shader that has floats
// of the instance too.
instance uniform float focused_layer = -1.0;

// The same over every biome, so they are no part of one, and only the editor shows them.
// How much of its colour a surface out of focus loses. Some stays, to tell water from grass.
const float MUTED_SHARE = 0.65;
// The grey it turns to is its own, this much nearer to a pale one.
const vec3 PALE_GREY = vec3(0.86);
const float PALE_SHARE = 0.35;
// How bright the eye sees red, green and blue.
const vec3 BRIGHTNESS = vec3(0.3, 0.59, 0.11);

// Whether what stands on the layers lowest and highest, and on none between them, is out of
// focus.
bool is_out_of_focus(float lowest, float highest) {
	return focused_layer >= 0.0
			&& abs(focused_layer - lowest) > 0.5 && abs(focused_layer - highest) > 0.5;
}

// The colour of a surface out of focus.
vec3 muted(vec3 color) {
	vec3 grey = vec3(dot(color, BRIGHTNESS));
	return mix(color, mix(grey, PALE_GREY, PALE_SHARE), MUTED_SHARE);
}
