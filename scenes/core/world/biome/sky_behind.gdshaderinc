// The sky of the biome in place, for the shaders that fade something into it: the fog of the blocks
// under the hole, and the veil behind the name of a level (SCN-06, RULE-07). BiomeSky gives its
// settings to all of them at once (ARC-16).

#include "res://scenes/core/world/biome/sky_gradient.gdshaderinc"

// The sky's colours, as BiomeSky gives them to the sky shader. They are plain numbers, not
// colours, on purpose: the sky blends its colours as they are picked, and the fog must blend
// the very same numbers to end in the same colour. Measured in Godot 4.8's Compatibility
// renderer, a block deep in the fog is the sky's colour, to within the sky's grain.
global uniform vec3 sky_top_color;
global uniform vec3 sky_center_color;
global uniform vec3 sky_bottom_color;
global uniform float sky_center_height;
global uniform int sky_kind;
global uniform float sky_tilt_degrees;
global uniform float sky_curve;
global uniform float sky_repeats;
global uniform float sky_steps;
global uniform float sky_top_reach;
global uniform float sky_bottom_reach;
global uniform vec3 sky_disc_color;
global uniform float sky_disc_x;
global uniform float sky_disc_y;
global uniform float sky_disc_radius;
global uniform float sky_disc_softness;

// The sky behind a pixel of a screen of viewport_size pixels: the same sky the sky shader
// paints there, in its shape and with its disc.
vec3 sky_behind(vec2 screen_uv, vec2 viewport_size) {
	Sky sky = Sky(
			sky_bottom_color, sky_center_color, sky_top_color, sky_center_height,
			sky_kind, sky_tilt_degrees, sky_curve, sky_repeats, sky_steps,
			sky_top_reach, sky_bottom_reach,
			sky_disc_color, vec2(sky_disc_x, sky_disc_y), sky_disc_radius, sky_disc_softness);
	return sky_at(sky, screen_uv, viewport_size);
}
