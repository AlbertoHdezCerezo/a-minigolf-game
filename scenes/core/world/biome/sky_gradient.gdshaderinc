// The sky of a biome, shared by the sky shader, which paints it behind the hole, and by the
// world shaders, which fade the blocks under the hole into it (SCN-05, SCN-06). One function
// for both, so the fog always ends in exactly the colour behind it.
//
// The sky is a blend through three colours, from the bottom colour through the centre colour
// to the top one. Where a pixel stands in that blend is its height in the sky, from 0 to 1.
// Left alone, that is its height on the screen. The sky's shape changes it. Its kind says
// how the blend runs: in straight bands, in arcs round a point, or in rays that fan out from
// one. A tilt turns it, repeats run it several times, steps cut it into flat bands, and the
// two reaches keep the blend close to the centre band. Last, a disc can lie over the blend.

// How wide the blend that smooths a hard edge is, in pixels: enough for a tilted or a round
// edge to show no stairs.
const float EDGE_PIXELS = 1.5;
// Under this curve arcs are straight bands and rays run side by side.
const float STRAIGHT_CURVE = 0.001;
// The kinds of sky, as SkyShapeConfig.Kind counts them. Bands are 0.
const int SKY_ARCS = 1;
const int SKY_RAYS = 2;

// A sky: the settings of a SkyConfig and of a SkyShapeConfig, as the shaders are given them.
struct Sky {
	vec3 bottom;
	vec3 center;
	vec3 top;
	// Height of the centre band in the blend: 0 at its bottom, 1 at its top.
	float center_height;
	int kind;
	float tilt_degrees;
	float curve;
	float repeats;
	float steps;
	float top_reach;
	float bottom_reach;
	vec3 disc_color;
	// The middle of the disc on the screen: (0, 0) at the bottom left, (1, 1) at the top right.
	vec2 disc_place;
	float disc_radius;
	float disc_softness;
};

// The height on the screen of a pixel. SCREEN_UV.y is 0 at the top of the screen: flipped,
// the height is 0 at the bottom.
float sky_height(vec2 screen_uv) {
	return 1.0 - screen_uv.y;
}

// Where a pixel is from the middle of the screen, in screen heights: x to the right, y up. A
// circle drawn in it is round on a screen of any shape.
vec2 sky_place(vec2 screen_uv, vec2 viewport_size) {
	return (screen_uv - 0.5) * vec2(viewport_size.x / viewport_size.y, -1.0);
}

// How far a place on the screen is along the sky's blend, in screen heights, from the band
// through the middle of the screen. In bands it grows along the blend's own up, which the
// tilt turns. In arcs it grows away from a point one radius under the middle of the screen, or
// towards a point one radius over it. In rays it grows across them, to the blend's own right:
// side by side they are straight, and from a point one radius over the middle of the screen,
// or under it, they fan out, each ray as wide at the middle of the screen as it would be
// straight.
float sky_along(Sky sky, vec2 place) {
	float turn = radians(sky.tilt_degrees);
	vec2 up = vec2(sin(turn), cos(turn));
	vec2 right = vec2(up.y, -up.x);
	bool is_straight = abs(sky.curve) < STRAIGHT_CURVE;
	float radius = 1.0 / max(abs(sky.curve), STRAIGHT_CURVE);
	if (sky.kind == SKY_RAYS) {
		if (is_straight) {
			return dot(place, right);
		}
		// Where the rays come from, and the way the one through the middle of the screen runs.
		vec2 source = sign(sky.curve) * up * radius;
		vec2 middle_ray = -sign(sky.curve) * up;
		vec2 from_source = place - source;
		return atan(dot(from_source, right), dot(from_source, middle_ray)) * radius;
	}
	if (sky.kind == SKY_ARCS && !is_straight) {
		vec2 middle = -sign(sky.curve) * up * radius;
		return sign(sky.curve) * (length(place - middle) - radius);
	}
	return dot(place, up);
}

// The height in the sky of a place on the screen, before any steps: run once, it goes from 0
// at one end of the screen to 1 at the other; run several times, it goes there and back that
// many times over the height of the screen, and on beyond it.
float sky_height_at(Sky sky, vec2 place) {
	float height = 0.5 + sky_along(sky, place);
	if (sky.repeats < 1.5) {
		return clamp(height, 0.0, 1.0);
	}
	return 1.0 - abs(mod(height * sky.repeats, 2.0) - 1.0);
}

// A height cut into flat bands: the first at 0, the last at 1. The edge between two bands is
// blended over a pixel and a half. Under two steps the height is left as it is.
float sky_stepped(float height, float steps, float pixel) {
	if (steps < 2.0) {
		return height;
	}
	float scaled = height * steps;
	float band = min(floor(scaled), steps - 1.0);
	float edge = EDGE_PIXELS * pixel * steps;
	float into_next = clamp((scaled - band - (1.0 - edge)) / edge, 0.0, 1.0);
	return min(band + into_next, steps - 1.0) / (steps - 1.0);
}

// The three colours by height in the sky: from the bottom colour up to the centre colour,
// then from the centre colour up to the top. A reach of 1 spreads that blend over the whole
// way to the end of the screen; less keeps it close to the centre band; 0 is a hard line.
vec3 sky_gradient(Sky sky, float height, float pixel) {
	float edge = EDGE_PIXELS * pixel;
	float below_span = max(sky.center_height * sky.bottom_reach, edge);
	float above_span = max((1.0 - sky.center_height) * sky.top_reach, edge);
	// 0 where the bottom colour is whole, 1 from the centre band up.
	float below = clamp((height - sky.center_height) / below_span + 1.0, 0.0, 1.0);
	// 0 up to the centre band, 1 where the top colour is whole.
	float above = clamp((height - sky.center_height) / above_span, 0.0, 1.0);
	return mix(mix(sky.bottom, sky.center, below), sky.top, above);
}

// The sky with its disc over it. A hard disc is whole up to its rim; a soft one fades from
// where its softness starts, at the middle for a softness of 1.
vec3 sky_with_disc(Sky sky, vec3 behind, vec2 place, float aspect, float pixel) {
	if (sky.disc_radius <= 0.0) {
		return behind;
	}
	vec2 middle = (sky.disc_place - 0.5) * vec2(aspect, 1.0);
	float rim = max(sky.disc_radius * sky.disc_softness, EDGE_PIXELS * pixel);
	float outside = (length(place - middle) - sky.disc_radius + rim) / rim;
	return mix(behind, sky.disc_color, 1.0 - smoothstep(0.0, 1.0, outside));
}

// The sky behind a pixel of a screen of viewport_size pixels, in its own shape.
vec3 sky_at(Sky sky, vec2 screen_uv, vec2 viewport_size) {
	// One pixel, in screen heights.
	float pixel = 1.0 / viewport_size.y;
	vec2 place = sky_place(screen_uv, viewport_size);
	float height = sky_stepped(sky_height_at(sky, place), sky.steps, pixel);
	return sky_with_disc(
			sky, sky_gradient(sky, height, pixel), place,
			viewport_size.x / viewport_size.y, pixel);
}
