// The sky of a biome (SCN-05, ART-01): the background the player sees behind the hole,
// painted flat on the screen like the backdrops of Monument Valley (REF-01). It is a
// vertical gradient through three colours (see sky_gradient.gdshaderinc). BiomeSky sets every
// uniform from a SkyConfig.
//
// The sky gives the hole no light: the tones of its faces are painted by the surface shaders
// (see painted_light.gdshaderinc).
//
// Every colour has a source_color hint, which tells Godot it is a colour as we pick it
// (#3A3647), so the screen shows exactly that colour. Measured in Godot 4.8's Compatibility
// renderer, the background also blends them as picked, so a gradient looks like the same
// gradient in a drawing tool.
shader_type sky;

#include "res://scenes/core/biome/sky_gradient.gdshaderinc"

// One step of an 8-bit screen colour: the size of the bands the grain hides.
const float COLOR_STEP = 1.0 / 255.0;

uniform vec3 top_color : source_color;
uniform vec3 center_color : source_color;
uniform vec3 bottom_color : source_color;
// Height of the centre band on the screen: 0 at the bottom, 1 at the top.
uniform float center_height : hint_range(0.05, 0.95) = 0.5;

// A different value from -0.5 to 0.5 for every pixel (interleaved gradient noise). Added at
// the size of one colour step, it breaks the bands a slow, dark gradient shows on a phone
// screen into a grain too fine to see.
float grain(vec2 pixel) {
	return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715)))) - 0.5;
}

vec3 background(vec2 screen_uv, vec2 pixel) {
	vec3 color = sky_gradient(
			bottom_color, center_color, top_color, center_height, sky_height(screen_uv));
	return color + grain(pixel) * COLOR_STEP;
}

void sky() {
	// The camera has no perspective (SCN-02): every pixel looks in the same direction, so the
	// background is painted by place on the screen, not by EYEDIR.
	COLOR = background(SCREEN_UV, FRAGCOORD.xy);
}
