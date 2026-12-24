// The reflection of the hole in the water: the hole drawn again upside down under the
// water, as one flat shape in the biome's reflection colour. It is given the hole's own
// meshes, turns each over at the height of the water and lays it flat on the water, moved
// along the camera's rays, so it stays where it is on screen and nothing under the water
// hides it. It shows only over the cells that hold water. A thing that moves over the hole
// is reflected the same way, from where it is. The surface drawn over it bends
// it (water_surface.gdshader).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "water_view.gdshaderinc"

global uniform vec4 water_color : source_color;
global uniform vec4 water_reflection_color : source_color;

// The height of the water, in the hole.
uniform float water_height = 0.0;
// The cells that hold water: one texel each, white where there is water.
uniform sampler2D cells : filter_nearest, repeat_disable;
// Where the texture lies on the ground of the hole: its corner (x, z) and its size.
uniform vec4 cells_region = vec4(0.0, 0.0, 1.0, 1.0);
// How much longer than what it shows the reflection is.
uniform float stretch = 1.5;
// The reflection fades into the water between these depths, by this much.
uniform float fade_start = 0.3;
uniform float fade_end = 1.125;
uniform float fade_strength = 0.6;
// How far over the bed the reflection lies, along the camera's ray.
uniform float lift = 0.012;
// How much of its depth a point keeps, so the nearer of two reflections is the one drawn.
uniform float order = 0.002;
uniform float min_lift = 0.002;

// Where a thing that moves over the hole is, for the reflection of one: its mesh is drawn
// from here, not from where the hole starts.
instance uniform vec3 moved = vec3(0.0);

varying float depth;
varying vec2 place;

void vertex() {
	vec3 shown = VERTEX + moved;
	vec3 turned = vec3(shown.x, water_height - (shown.y - water_height) * stretch, shown.z);
	vec3 toward = water_toward_camera(MODELVIEW_MATRIX, PROJECTION_MATRIX, turned);
	depth = water_height - turned.y;
	// A camera that does not look down sees no reflection: every point then lands on one
	// place and nothing is drawn.
	float reach = toward.y > 0.001 ? depth / toward.y : 0.0;
	vec3 on_water = turned + toward * reach;
	VERTEX = on_water + toward * max(lift - order * reach, min_lift);
	if (toward.y <= 0.001) {
		VERTEX = vec3(0.0);
	}
	place = on_water.xz;
}

void fragment() {
	vec2 cell = (place - cells_region.xy) / cells_region.zw;
	if (depth < 0.0 || texture(cells, cell).r < 0.5) {
		discard;
	}
	float fade = smoothstep(fade_start, fade_end, depth) * fade_strength;
	ALBEDO = mix(water_reflection_color.rgb, water_color.rgb, fade);
}
