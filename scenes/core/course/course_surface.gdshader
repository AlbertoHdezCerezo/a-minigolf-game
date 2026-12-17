// A surface of the hole in one of the biome's colours, lit by the biome's painted light and
// faded into the fog below (ART-01, SCN-06). See painted_light.gdshaderinc for how the light
// works.
shader_type spatial;
// The painted light replaces Godot's own ambient light and highlights. Both sides are drawn,
// so a block opened by an occlusion cutout shows its inside, not the sky (SCN-07).
render_mode ambient_light_disabled, specular_disabled, cull_disabled;

#include "res://scenes/core/biome/painted_light.gdshaderinc"
#include "res://utils/shaders/occlusion_cutout.gdshaderinc"

global uniform vec4 floor_color : source_color;
global uniform vec4 wall_color : source_color;
global uniform vec4 cup_color : source_color;
global uniform vec4 tee_color : source_color;

// Which of the biome's colours this surface takes, in the order of the hint below.
const int WALL = 1;
const int CUP = 2;
const int TEE = 3;
uniform int surface : hint_enum("Floor", "Wall", "Cup", "Tee") = 0;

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
	vec3 base_color = floor_color.rgb;
	if (surface == WALL) {
		base_color = wall_color.rgb;
	} else if (surface == CUP) {
		base_color = cup_color.rgb;
	} else if (surface == TEE) {
		base_color = tee_color.rgb;
	}

	vec3 color = painted(base_color, world_normal, world_height);
	float shadow_share = sun_shadow_share(world_normal);
	float fog = fog_amount(world_height);
	ALBEDO = out_of_fog(lit_by_sun(color, shadow_share), fog);
	EMISSION = into_fog(kept_in_shadow(color, shadow_share), fog, SCREEN_UV);
}

void light() {
	// The sun adds nothing but its shadow: 1 in the open, 0 where something blocks it.
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += vec3(ATTENUATION);
	}
}
