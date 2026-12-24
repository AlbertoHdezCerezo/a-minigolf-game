// The glass of the UI: it shows what is behind it blurred and a little more vivid, tinted,
// with a hairline around it. It is a pill unless its corners are given a smaller radius. The
// blur reads the screen from a smaller copy of it, a few times around each pixel, which is
// cheap enough for the Compatibility renderer. It is measured in its own pixels, so it looks
// the same on a dense screen. A UiPanel with this as its material tells it its size, corners,
// tint, rim and opacity; the pill and the zoom of the level game HUD still set them by hand
// (ARC-21, HUD-01, HUD-02, HUD-03, PLAT-06).
shader_type canvas_item;

// How far from the pixel the screen is read again, in pixels of the smaller copy.
const float SPREAD = 0.75;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// The size of what it draws, in pixels.
uniform vec2 size = vec2(110.0, 32.0);
// How much is blurred: each step doubles it. 0 is clear glass.
uniform float blur : hint_range(0.0, 6.0) = 3.0;
// How vivid the colours behind are: 1 leaves them as they are.
uniform float saturation : hint_range(0.0, 3.0) = 1.8;
// The tint over the glass; its alpha says how much.
uniform vec4 tint : source_color = vec4(0.0);
// The hairline's colour; its alpha says how solid it is.
uniform vec4 rim_color : source_color = vec4(1.0, 1.0, 1.0, 0.35);
// The hairline's width in pixels.
uniform float rim_width = 1.0;
// How solid the whole glass is: 0 is no glass at all.
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
// How round the corners are, in pixels: never more than a pill's, which is the default.
uniform float corner_radius = 10000.0;

// Returns the distance from its edge in pixels: negative inside.
float pill_distance(vec2 uv) {
	vec2 from_centre = (uv - vec2(0.5)) * size;
	float radius = min(corner_radius, min(size.x, size.y) * 0.5);
	vec2 corner = abs(from_centre) - size * 0.5 + vec2(radius);
	return length(max(corner, vec2(0.0))) + min(max(corner.x, corner.y), 0.0) - radius;
}

void fragment() {
	float edge_distance = pill_distance(UV);
	// The size of a screen pixel in the pill's pixels. Taken from the quad, where it is the
	// same everywhere: the distance to the edge is flat along the pill's centre line.
	float pixel = max(fwidth(UV.y) * size.y, 0.0001);
	float inside = clamp(0.5 - edge_distance / pixel, 0.0, 1.0);

	// The smaller copy of the screen to read: a dense screen has more pixels to blur over.
	float level = blur > 0.0 ? max(blur - log2(pixel), 0.0) : 0.0;
	vec2 step_size = SCREEN_PIXEL_SIZE * exp2(level) * SPREAD;
	vec3 behind = textureLod(screen, SCREEN_UV, level).rgb * 2.0;
	behind += textureLod(screen, SCREEN_UV + step_size * vec2(1.0, 1.0), level).rgb;
	behind += textureLod(screen, SCREEN_UV + step_size * vec2(-1.0, 1.0), level).rgb;
	behind += textureLod(screen, SCREEN_UV + step_size * vec2(1.0, -1.0), level).rgb;
	behind += textureLod(screen, SCREEN_UV + step_size * vec2(-1.0, -1.0), level).rgb;
	behind /= 6.0;

	float grey = dot(behind, vec3(0.299, 0.587, 0.114));
	vec3 glass = max(mix(vec3(grey), behind, saturation), vec3(0.0));
	glass = mix(glass, tint.rgb, tint.a);
	float on_rim = clamp(0.5 + (edge_distance + rim_width) / pixel, 0.0, 1.0);
	glass = mix(glass, rim_color.rgb, on_rim * rim_color.a);
	COLOR = vec4(glass, inside * opacity);
}
