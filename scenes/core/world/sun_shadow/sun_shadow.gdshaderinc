// Whether a place in the world is in the level's sun (SCN-05, ARC-10). What the hole shades is read
// from the image SunShadowMap drew once, and the shadow of the ball is worked out: a place is in it
// when its ray to the sun meets the ball. SunShadow writes the parameters (ARC-16).
//
//   float shaded = 1.0 - in_sun(world, world_normal);
//
// Call it for every pixel, never inside a branch: some phones get fwidth wrong there.
//
// The file that includes it includes painted_light.gdshaderinc first, for sun_direction.

// The highest thing on each ray of the sun, as SunShadowMap says.
global uniform highp sampler2D sun_shadow_map : filter_nearest, repeat_disable;
// Where the image lies: its corner (x, z) and its size, in metres. A size of 0 is no image.
global uniform highp vec4 sun_shadow_area;
// The height of its lowest value and the reach of them all.
global uniform highp vec2 sun_shadow_heights;
// The ball: its centre and its radius. A radius of 0 is no ball.
global uniform highp vec4 sun_shadow_ball;
// 1 on the hole the shadows belong to. 0 on the others that are drawn beside the game, which show
// no shadows.
instance uniform float catches_sun_shadow = 0.0;

// The same as in SunShadowMap.
const float LOWEST_SUN = 0.05;
// The same as in sun_shadow_height.gdshader.
const float DIGITS = 192.0;
const float FIRST_BYTE = 63.0;
// How much higher than a place something must be to shade it, in texels: where a ramp meets a
// floor, the texel of the one must not shade the other.
const float TOLERANCE = 0.75;

// 1 where nothing on the ray of a texel is higher than height, 0 where something is.
float sun_over(ivec2 texel, highp float height) {
	highp vec2 digits = floor(texelFetch(sun_shadow_map, texel, 0).rg * 255.0 + 0.5) - FIRST_BYTE;
	highp float value = (digits.r * DIGITS + digits.g) / (DIGITS * DIGITS - 1.0);
	highp float top = sun_shadow_heights.x + value * sun_shadow_heights.y;
	return digits.r >= 0.0 && top > height ? 0.0 : 1.0;
}

// How much of the sun the hole lets through to a place on a face that points along normal: the
// four texels round its ray, blended.
float sun_past_hole(highp vec3 world, vec3 normal) {
	if (sun_shadow_area.z <= 0.0) {
		return 1.0;
	}
	highp vec2 slant = sun_direction.xz / max(sun_direction.y, LOWEST_SUN);
	ivec2 size = textureSize(sun_shadow_map, 0);
	highp float texel = sun_shadow_area.z / float(size.x);
	highp vec2 place = (world.xz - slant * world.y - sun_shadow_area.xy) / texel - 0.5;
	ivec2 first = ivec2(floor(place));
	if (any(lessThan(first, ivec2(0))) || any(greaterThan(first, size - 2))) {
		return 1.0;
	}
	highp vec2 share = place - floor(place);
	// A slope is as high at each texel as its own plane is there, so it never shades itself.
	highp vec2 climb = -normal.xz / max(normal.y + dot(normal.xz, slant), 0.05) * texel;
	highp float height = world.y + TOLERANCE * texel - dot(climb, share);
	float north = mix(
			sun_over(first, height), sun_over(first + ivec2(1, 0), height + climb.x), share.x);
	float south = mix(
			sun_over(first + ivec2(0, 1), height + climb.y),
			sun_over(first + ivec2(1, 1), height + climb.x + climb.y),
			share.x);
	return mix(north, south, share.y);
}

// How much of the sun the ball lets through to a place, with an edge one pixel wide.
float sun_past_ball(highp vec3 world) {
	highp vec3 to_ball = sun_shadow_ball.xyz - world;
	highp float along = dot(to_ball, sun_direction);
	highp float missed_by = length(to_ball - along * sun_direction);
	float pixel = max(fwidth(missed_by), 0.00001);
	float past = smoothstep(-0.5, 0.5, (missed_by - sun_shadow_ball.w) / pixel);
	return sun_shadow_ball.w > 0.0 && along > 0.0 ? past : 1.0;
}

// How much of the sun reaches a place on a face that points along normal: 1 in the open, 0 in
// the shade.
float in_sun(highp vec3 world, vec3 normal) {
	// Worked out for every pixel: fwidth needs its neighbours too.
	float past_ball = sun_past_ball(world);
	// A face that does not point up shows no shadow, so nothing is read for it.
	if (catches_sun_shadow < 0.5 || normal.y <= 0.0) {
		return 1.0;
	}
	return min(past_ball, sun_past_hole(world, normal));
}
