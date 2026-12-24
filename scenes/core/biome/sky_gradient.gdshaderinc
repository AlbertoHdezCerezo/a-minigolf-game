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

// The same colours as a glow round the middle of the screen, the way the level editor shows
// a biome: the centre colour a little lighter in the middle, the centre colour as picked
// nearly halfway out, and at the rim the top and bottom colours, by height.
vec3 sky_glow(vec3 bottom, vec3 center, vec3 top, vec2 screen_uv) {
	// 0 in the middle of the screen, 1 on an ellipse a little wider than the screen is high.
	float from_middle = min(length((screen_uv - 0.5) / vec2(0.7, 0.6)), 1.0);
	vec3 rim = mix(bottom, top, sky_height(screen_uv));
	vec3 middle = mix(center, vec3(1.0), 0.1);
	vec3 inner = mix(middle, center, clamp(from_middle / 0.45, 0.0, 1.0));
	return mix(inner, rim, clamp((from_middle - 0.45) / 0.55, 0.0, 1.0));
}

// The sky behind a pixel of the screen. roundness picks the look: 0 is the game's bands by
// height, 1 the editor's glow round the middle.
vec3 sky_at(
		vec3 bottom, vec3 center, vec3 top, float center_height, float roundness,
		vec2 screen_uv) {
	vec3 bands = sky_gradient(bottom, center, top, center_height, sky_height(screen_uv));
	// The game never shows the glow: it does not pay for it.
	if (roundness <= 0.0) {
		return bands;
	}
	return mix(bands, sky_glow(bottom, center, top, screen_uv), roundness);
}
