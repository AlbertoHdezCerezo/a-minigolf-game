// The sky of a biome (SCN-05, ART-01). It holds two things that Godot ties to one sky: a
// picture and a light. BiomeSky sets the picture's uniforms from a SkyConfig, BiomeAmbient
// the light's from an AmbientConfig.
//
// Godot runs a sky shader for two different jobs, and this one answers each differently:
//
// 1. The background: what the player sees behind the hole, painted flat on the screen like
//    the backdrops of Monument Valley (REF-01): a vertical gradient. See background().
// 2. The ambient light. Godot also renders the sky into a small cubemap (six square pictures
//    around the scene) and lights every surface with it: a face that looks up takes the
//    colour the cubemap has above, a face that looks down the colour it has below. For this
//    job the shader paints the two ambient colours instead of the background, so the ambient
//    light can be bright and cool while the background stays dark. See ambient_light().
//
// AT_CUBEMAP_PASS tells the two jobs apart. Nothing here changes over time, so Godot builds
// the cubemap once and again only when a uniform changes (ARC-01).
//
// Every colour has a source_color hint, which tells Godot it is a colour as we pick it
// (#3A3647), so the screen shows exactly that colour. Measured in Godot 4.8's Compatibility
// renderer, the background also blends them as picked, so a gradient looks like the same
// gradient in a drawing tool.
shader_type sky;

// One step of an 8-bit screen colour: the size of the bands the grain hides.
const float COLOR_STEP = 1.0 / 255.0;

group_uniforms background;
uniform vec3 top_color : source_color;
uniform vec3 center_color : source_color;
uniform vec3 bottom_color : source_color;
// Height of the centre band on the screen: 0 at the bottom, 1 at the top.
uniform float center_height : hint_range(0.05, 0.95) = 0.5;

group_uniforms ambient;
// Light reaching faces that point up.
uniform vec3 ambient_above_color : source_color;
// Light reaching faces that point down.
uniform vec3 ambient_below_color : source_color;

// The three colours by height on the screen (0 at the bottom, 1 at the top): a straight blend
// from the bottom colour up to the centre colour, then from the centre colour up to the top.
vec3 gradient(float height) {
	// 0 at the bottom of the screen, 1 from the centre band up.
	float below = clamp(height / center_height, 0.0, 1.0);
	// 0 up to the centre band, 1 at the top of the screen.
	float above = clamp((height - center_height) / (1.0 - center_height), 0.0, 1.0);
	return mix(mix(bottom_color, center_color, below), top_color, above);
}

// A different value from -0.5 to 0.5 for every pixel (interleaved gradient noise). Added at
// the size of one colour step, it breaks the bands a slow, dark gradient shows on a phone
// screen into a grain too fine to see.
float grain(vec2 pixel) {
	return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715)))) - 0.5;
}

vec3 background(vec2 screen_uv, vec2 pixel) {
	// SCREEN_UV.y is 0 at the top of the screen: flipped, height is 0 at the bottom.
	return gradient(1.0 - screen_uv.y) + grain(pixel) * COLOR_STEP;
}

// EYEDIR is the direction a pixel of the cubemap looks in. Its y goes from -1 (straight
// down) to 1 (straight up): brought to 0..1, it blends the colour from below into the colour
// from above. A wall looks at the horizon and gets an even mix of the two.
vec3 ambient_light(vec3 direction) {
	return mix(ambient_below_color, ambient_above_color, direction.y * 0.5 + 0.5);
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = ambient_light(EYEDIR);
	} else {
		// The camera has no perspective (SCN-02): every pixel looks in the same direction,
		// so the background is painted by place on the screen, not by EYEDIR.
		COLOR = background(SCREEN_UV, FRAGCOORD.xy);
	}
}
