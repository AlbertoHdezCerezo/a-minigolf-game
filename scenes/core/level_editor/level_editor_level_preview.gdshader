// The picture of a level on its card, in a box with round corners. Until the picture is
// made it is the sky of the level's biome, the same glow round the middle the editor shows.
shader_type canvas_item;

#include "res://scenes/core/biome/sky_gradient.gdshaderinc"

// The size of the picture, and how round its corners are.
uniform vec2 size = vec2(262.0, 150.0);
uniform float corner_radius = 11.0;
uniform vec3 bottom_color : source_color = vec3(0.23, 0.21, 0.28);
uniform vec3 center_color : source_color = vec3(0.26, 0.25, 0.35);
uniform vec3 top_color : source_color = vec3(0.23, 0.21, 0.28);
// 1 when the picture of the level is drawn, 0 when only its sky is.
uniform float picture_share = 0.0;

// Where a pixel is in the picture, from its top left corner.
varying vec2 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec3 sky = sky_glow(bottom_color, center_color, top_color, place / size);
	// How far outside the rounded outline the pixel is: negative inside it.
	vec2 from_corner = abs(place - size * 0.5) - size * 0.5 + corner_radius;
	float outside = length(max(from_corner, 0.0)) + min(max(from_corner.x, from_corner.y), 0.0)
			- corner_radius;
	float inside = clamp(0.5 - outside / max(fwidth(outside), 0.0001), 0.0, 1.0);
	COLOR = vec4(mix(sky, COLOR.rgb, picture_share), COLOR.a * inside);
}
