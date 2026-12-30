// The sky of a biome (SCN-05, ART-01): the background the player sees behind the hole,
// painted flat on the screen like the backdrops of Monument Valley (REF-01). It is a
// blend through three colours in the shape the biome gives it, with a disc over it (see
// sky_gradient.gdshaderinc). BiomeSky sets every uniform from a SkyConfig and a SkyShapeConfig.
//
// The sky gives the hole no light: the tones of its faces are painted by the surface shaders
// (see painted_light.gdshaderinc).
//
// Every colour has a source_color hint, which tells Godot it is a colour as we pick it
// (#3A3647), so the screen shows exactly that colour. Measured in Godot 4.8's Compatibility
// renderer, the background also blends them as picked, so a gradient looks like the same
// gradient in a drawing tool.
shader_type sky;

#include "res://scenes/core/world/biome/sky_gradient.gdshaderinc"

// One step of an 8-bit screen colour: the size of the bands the grain hides.
const float COLOR_STEP = 1.0 / 255.0;

uniform vec3 top_color : source_color;
uniform vec3 center_color : source_color;
uniform vec3 bottom_color : source_color;
// Height of the centre band on the screen: 0 at the bottom, 1 at the top.
uniform float center_height : hint_range(0.05, 0.95) = 0.5;
// The shape of the blend and the disc over it: see SkyShapeConfig.
uniform int kind : hint_enum("Bands", "Arcs", "Rays") = 0;
uniform float tilt_degrees : hint_range(-90.0, 90.0) = 0.0;
uniform float curve : hint_range(-3.0, 3.0) = 0.0;
uniform float repeats : hint_range(1.0, 12.0, 1.0) = 1.0;
uniform float steps : hint_range(0.0, 12.0, 1.0) = 0.0;
uniform float top_reach : hint_range(0.0, 1.0) = 1.0;
uniform float bottom_reach : hint_range(0.0, 1.0) = 1.0;
uniform vec3 disc_color : source_color;
uniform float disc_x : hint_range(0.0, 1.0) = 0.5;
uniform float disc_y : hint_range(0.0, 1.0) = 0.5;
uniform float disc_radius : hint_range(0.0, 1.5) = 0.0;
uniform float disc_softness : hint_range(0.0, 1.0) = 0.0;

// A different value from -0.5 to 0.5 for every pixel (interleaved gradient noise). Added at
// the size of one colour step, it breaks the bands a slow, dark gradient shows on a phone
// screen into a grain too fine to see.
float grain(vec2 pixel) {
	return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715)))) - 0.5;
}

vec3 background(vec2 screen_uv, vec2 pixel) {
	Sky sky = Sky(
			bottom_color, center_color, top_color, center_height,
			kind, tilt_degrees, curve, repeats, steps, top_reach, bottom_reach,
			disc_color, vec2(disc_x, disc_y), disc_radius, disc_softness);
	// A sky shader is not told the size of the screen: a pixel's place over its share of the
	// screen gives it.
	vec2 viewport_size = pixel / max(screen_uv, vec2(0.0001));
	return sky_at(sky, screen_uv, viewport_size) + grain(pixel) * COLOR_STEP;
}

void sky() {
	// The camera has no perspective (SCN-02): every pixel looks in the same direction, so the
	// background is painted by place on the screen, not by EYEDIR.
	COLOR = background(SCREEN_UV, FRAGCOORD.xy);
}
