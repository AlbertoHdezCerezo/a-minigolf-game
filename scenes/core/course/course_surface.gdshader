// A surface of the hole in the biome's colours for its material, lit by the biome's painted
// light and faded into the fog below (ART-01, SCN-06). See painted_light.gdshaderinc for how
// the light works.
shader_type spatial;
// The painted light replaces Godot's own ambient light and highlights. Both sides are drawn,
// so a block opened by an occlusion cutout shows its inside, not the sky (SCN-07).
render_mode ambient_light_disabled, specular_disabled, cull_disabled;

#include "res://scenes/core/biome/painted_light.gdshaderinc"
#include "res://utils/shaders/occlusion_cutout.gdshaderinc"

global uniform vec4 ground_top_color : source_color;
global uniform vec4 ground_lit_color : source_color;
global uniform vec4 ground_shade_color : source_color;
global uniform vec4 floor_top_color : source_color;
global uniform vec4 floor_lit_color : source_color;
global uniform vec4 floor_shade_color : source_color;
global uniform vec4 wall_top_color : source_color;
global uniform vec4 wall_lit_color : source_color;
global uniform vec4 wall_shade_color : source_color;
global uniform vec4 cup_color : source_color;
global uniform vec4 tee_color : source_color;

// Which of the biome's materials this surface is, in the order of the hint below. The floor
// is what the ball rolls on, the ground the blocks under it, the wall the borders. The cup and
// the tee have one colour each.
const int WALL = 1;
const int CUP = 2;
const int TEE = 3;
const int GROUND = 4;
uniform int surface : hint_enum("Floor", "Wall", "Cup", "Tee", "Ground") = 0;

void fragment() {
	// NORMAL and VERTEX are relative to the camera here; the light is fixed in the world.
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float world_height = world.y;
	// Whatever must stay visible shows through this surface (SCN-07). The shadow pass skips
	// the cut, so the surface's shadow stays whole.
	vec3 view_ray = occlusion_cutout_view_ray(INV_VIEW_MATRIX, PROJECTION_MATRIX, world);
	if (!IN_SHADOW_PASS && occlusion_cutout(world, view_ray)) {
		discard;
	}
	vec3 color;
	if (surface == WALL) {
		// Border walls have no gradient: they are too low to need one.
		color = painted(
				wall_top_color.rgb, wall_lit_color.rgb, wall_shade_color.rgb, world_normal);
	} else if (surface == CUP) {
		color = cup_color.rgb;
	} else if (surface == TEE) {
		color = tee_color.rgb;
	} else if (surface == GROUND) {
		color = painted(
				ground_top_color.rgb, ground_lit_color.rgb, ground_shade_color.rgb,
				world_normal);
		color = deepened(color, world_normal, world_height);
	} else {
		color = painted(
				floor_top_color.rgb, floor_lit_color.rgb, floor_shade_color.rgb, world_normal);
		color = deepened(color, world_normal, world_height);
	}
	// Shadows fall on what the ball rolls on and the blocks' tops, never on a border wall:
	// a patch of shadow on a wall's top reads as a stain.
	float shadow_share = surface == WALL ? 0.0 : sun_shadow_share(world_normal);
	float fog = fog_amount(world_height);
	ALBEDO = out_of_fog(lit_by_sun(color, shadow_share), fog);
	EMISSION = into_fog(kept_in_shadow(color, shadow_share), fog, SCREEN_UV, VIEWPORT_SIZE);
}

void light() {
	// The sun adds nothing but its shadow: 1 in the open, 0 where something blocks it.
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += vec3(ATTENUATION);
	}
}
