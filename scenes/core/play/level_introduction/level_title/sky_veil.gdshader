// A soft veil over the hole, behind the name and the limits of a level, so they read over any hole
// (RULE-07). What is behind it is blurred and takes part of the biome's own sky, so the hole still
// shows through. Towards the lower end both ease off, and the hole is clear again. It needs a
// BackBufferCopy before it.
shader_type canvas_item;

#include "res://scenes/core/world/biome/sky_behind.gdshaderinc"

// The places around a pixel the screen is read at: rings of a spiral, which leave no pattern.
const int READS = 16;
const float GOLDEN_ANGLE = 2.39996;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// How high the rect is, as its node has it too, and how much of it, up from its lower end, the veil
// takes to be whole: in the rect's own pixels.
uniform float height = 1190.0;
uniform float fade = 150.0;
// How much is blurred where it is whole: each step doubles it.
uniform float blur : hint_range(0.0, 6.0) = 4.5;
// How much of the sky it takes there: at 1 the hole is not seen at all.
uniform float tint : hint_range(0.0, 1.0) = 0.68;

vec3 blurred(vec2 at, vec2 pixel, float reach) {
	// Reads that far apart need a smaller copy of the screen, about as coarse as their distance.
	float level = max(log2(max(reach, 1.0)) - 1.5, 0.0);
	vec3 sum = vec3(0.0);
	for (int index = 0; index < READS; index++) {
		float far = sqrt((float(index) + 0.5) / float(READS)) * reach;
		float angle = float(index) * GOLDEN_ANGLE;
		sum += textureLod(screen, at + vec2(cos(angle), sin(angle)) * far * pixel, level).rgb;
	}
	return sum / float(READS);
}

void fragment() {
	float whole = COLOR.a * smoothstep(0.0, fade, (1.0 - UV.y) * height);
	// A dense screen has more pixels to blur over.
	float dense = 1.0 / max(fwidth(UV.y) * height, 0.0001);
	float reach = (exp2(blur * whole) - 1.0) * dense;
	vec3 behind = blurred(SCREEN_UV, SCREEN_PIXEL_SIZE, reach);
	vec3 sky = sky_behind(SCREEN_UV, 1.0 / SCREEN_PIXEL_SIZE);
	COLOR = vec4(mix(behind, sky, tint * whole), smoothstep(0.0, 0.05, whole));
}
