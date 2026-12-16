// The gradient of a biome's sky, shared by the sky shader, which paints it behind the hole,
// and by the world shaders, which fade the blocks under the hole into it (SCN-05, SCN-06).
// One function for both, so the fog always ends in exactly the colour behind it.

// The three colours by height on the screen (0 at the bottom, 1 at the top): a straight blend
// from the bottom colour up to the centre colour, then from the centre colour up to the top.
// center_height is the height of the centre band.
vec3 sky_gradient(vec3 bottom, vec3 center, vec3 top, float center_height, float height) {
	// 0 at the bottom of the screen, 1 from the centre band up.
	float below = clamp(height / center_height, 0.0, 1.0);
	// 0 up to the centre band, 1 at the top of the screen.
	float above = clamp((height - center_height) / (1.0 - center_height), 0.0, 1.0);
	return mix(mix(bottom, center, below), top, above);
}

// The height on the screen of a pixel. SCREEN_UV.y is 0 at the top of the screen: flipped,
// the height is 0 at the bottom.
float sky_height(vec2 screen_uv) {
	return 1.0 - screen_uv.y;
}
