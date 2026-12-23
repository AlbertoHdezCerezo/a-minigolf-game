// The painted light of a biome (SCN-05, ART-01, REF-01): the tone of a surface comes from
// the way it points and from its height, not from a light. Every world shader includes this
// file, so the whole hole is lit the same way.
//
// A surface shader uses it in three steps:
//
//   vec3 colour = painted(base_colour, world_normal, world_height);   // tones and depth
//   float share = sun_shadow_share(world_normal);                     // floors only
//   ALBEDO = lit_by_sun(colour, share);       // the part the sun's shadow takes away
//   EMISSION = kept_in_shadow(colour, share); // the part that always shows
//
// and in light() it adds sun_visibility() to DIFFUSE_LIGHT. In the open the two parts add
// up to the painted colour exactly; in the sun's shadow only the second one shows.
//
// Last, the fog (SCN-06): below a height the surface fades into the sky behind it.
//
//   float fog = fog_amount(world_height);
//   ALBEDO = out_of_fog(ALBEDO, fog);
//   EMISSION = into_fog(EMISSION, fog, SCREEN_UV);
//
// It expects one directional light, the shadow caster of the level's sun: a second one would
// brighten the floors past their painted colour.
//
// BiomeAmbient writes the ambient parameters, BiomeDepth the depth's, BiomeFog the fog's,
// BiomeSky the sky's and LevelSun the sun's (ARC-16).

#include "res://scenes/core/biome/sky_gradient.gdshaderinc"

// Tones by the way a face points, and the tone of a floor in the sun's shadow. Each one
// multiplies the surface's colour.
global uniform vec4 ambient_top_tint : source_color;
global uniform vec4 ambient_light_side_tint : source_color;
global uniform vec4 ambient_shade_side_tint : source_color;
global uniform vec4 ambient_shadow_tint : source_color;

// Where the level's sun stands: a vector of length 1 pointing at it. Its flat part picks the
// walls on the light side. The sun only casts shadows; a strength of 0 means no sun, or no
// visible shadows.
global uniform vec3 sun_direction;
global uniform float sun_shadow_strength;

// The soft darkening of walls towards their base. A strength of 0 switches it off.
global uniform float depth_strength;
global uniform vec4 depth_tint : source_color;
global uniform float depth_top_height;
global uniform float depth_distance;

// The fog under the hole: none at its top and above, complete at its bottom and below. A
// strength of 0 switches it off.
global uniform float fog_strength;
global uniform float fog_top;
global uniform float fog_bottom;

// The sky's colours, as BiomeSky gives them to the sky shader. They are plain numbers, not
// colours, on purpose: the sky blends its colours as they are picked, and the fog must blend
// the very same numbers to end in the same colour. Measured in Godot 4.8's Compatibility
// renderer, a block deep in the fog is the sky's colour, to within the sky's grain.
global uniform vec3 sky_top_color;
global uniform vec3 sky_center_color;
global uniform vec3 sky_bottom_color;
global uniform float sky_center_height;

// How much a face points up: 1 for a floor, 0 for a wall or a ceiling, between on a slope.
float facing_up(vec3 normal) {
	return clamp(normal.y, 0.0, 1.0);
}

// The tone of a face. A wall is on the light side when it faces the light, on the shade side
// when it faces away or sideways; a slope blends from its wall tone to the top tone.
vec3 tone(vec3 normal) {
	vec2 flat_normal = normal.xz;
	float flat_length = length(flat_normal);
	vec2 flat_light = sun_direction.xz;
	float light_length = length(flat_light);
	// A face that points straight up or down has no side: it counts as shade below the top.
	// So does every wall under a sun straight overhead.
	float facing_light = flat_length > 0.001 && light_length > 0.001
			? clamp(dot(flat_normal / flat_length, flat_light / light_length), 0.0, 1.0)
			: 0.0;
	// A face that points down goes to the shade tone the more it does, so the underside of a
	// ball has no sudden edge.
	if (normal.y < 0.0) {
		facing_light *= flat_length;
	}
	vec3 side = mix(ambient_shade_side_tint.rgb, ambient_light_side_tint.rgb, facing_light);
	return mix(side, ambient_top_tint.rgb, facing_up(normal));
}

// The tone of the depth at a height: white (no change) at its top and above, the depth tint
// at its bottom and below. Floors are left out, so a low deck keeps its colour.
vec3 depth_tone(vec3 normal, float height) {
	float depth = clamp((depth_top_height - height) / depth_distance, 0.0, 1.0);
	float amount = depth * depth_strength * (1.0 - facing_up(normal));
	return mix(vec3(1.0), depth_tint.rgb, amount);
}

// The colour of a surface in the open. The normal and the height are in world space.
vec3 painted(vec3 base_color, vec3 normal, float height) {
	return base_color * tone(normal) * depth_tone(normal, height);
}

// How much of the sun's shadow a face shows: all of it on a floor, none on a wall. Walls
// already have their tones, and shadows drawn across them look rough.
float sun_shadow_share(vec3 normal) {
	return facing_up(normal) * sun_shadow_strength;
}

// The part of a painted colour that the sun's shadow takes away.
vec3 lit_by_sun(vec3 color, float shadow_share) {
	return color * shadow_share * (vec3(1.0) - ambient_shadow_tint.rgb);
}

// The part of a painted colour that shows even in the sun's shadow.
vec3 kept_in_shadow(vec3 color, float shadow_share) {
	return color - lit_by_sun(color, shadow_share);
}

// How deep a point is in the fog: 0 above it, 1 where it is complete, eased in between so the
// fade has no visible start or end.
float fog_amount(float height) {
	float depth = (fog_top - height) / max(fog_top - fog_bottom, 0.001);
	return smoothstep(0.0, 1.0, depth) * fog_strength;
}

// The sky behind a pixel: the same gradient the sky shader paints there.
vec3 sky_behind(vec2 screen_uv) {
	return sky_gradient(
			sky_bottom_color, sky_center_color, sky_top_color,
			sky_center_height, sky_height(screen_uv));
}

// The part of a surface that the sun's shadow takes away, thinned by the fog.
vec3 out_of_fog(vec3 lit, float fog) {
	return lit * (1.0 - fog);
}

// The part of a surface that always shows, faded into the sky behind it.
vec3 into_fog(vec3 kept, float fog, vec2 screen_uv) {
	return mix(kept, sky_behind(screen_uv), fog);
}
