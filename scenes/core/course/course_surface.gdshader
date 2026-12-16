// A surface of the hole in one of the biome's colours, lit by the biome's painted light and
// faded into the fog below (ART-01, SCN-06). See painted_light.gdshaderinc for how the light
// works. The occlusion cutout (SCN-07) is added with its own ticket.
shader_type spatial;
// The painted light replaces Godot's own ambient light and highlights.
render_mode ambient_light_disabled, specular_disabled;

#include "res://scenes/core/biome/painted_light.gdshaderinc"

global uniform vec4 floor_color : source_color;
global uniform vec4 wall_color : source_color;

// Which of the biome's colours this surface takes.
uniform int surface : hint_enum("Floor", "Wall") = 0;

void fragment() {
	// NORMAL and VERTEX are relative to the camera here; the light is fixed in the world.
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float world_height = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	vec3 base_color = surface == 1 ? wall_color.rgb : floor_color.rgb;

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
