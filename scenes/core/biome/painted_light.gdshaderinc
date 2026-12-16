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
// It expects one directional light, the biome's sun: a second one would brighten the floors
// past their painted colour.
//
// BiomeAmbient writes the ambient parameters, BiomeDepth the depth's and BiomeSun the sun's
// (ARC-16).

// Tones by the way a face points. Each one multiplies the surface's colour.
global uniform vec4 ambient_top_tint : source_color;
global uniform vec4 ambient_light_side_tint : source_color;
global uniform vec4 ambient_shade_side_tint : source_color;
// Where the light comes from, flat on the ground (x, z), length 1.
global uniform vec2 ambient_light_direction;

// The soft darkening of walls towards their base. A strength of 0 switches it off.
global uniform float depth_strength;
global uniform vec4 depth_tint : source_color;
global uniform float depth_top_height;
global uniform float depth_distance;

// The sun only casts shadows. A strength of 0 means no sun, or no visible shadows.
global uniform vec4 sun_shadow_tint : source_color;
global uniform float sun_shadow_strength;

// How much a face points up: 1 for a floor, 0 for a wall or a ceiling, between on a slope.
float facing_up(vec3 normal) {
	return clamp(normal.y, 0.0, 1.0);
}

// The tone of a face. A wall is on the light side when it faces the light, on the shade side
// when it faces away or sideways; a slope blends from its wall tone to the top tone.
vec3 tone(vec3 normal) {
	vec2 flat_normal = normal.xz;
	float flat_length = length(flat_normal);
	// A face that points straight up or down has no side: it counts as shade below the top.
	float facing_light = flat_length > 0.001
			? clamp(dot(flat_normal / flat_length, ambient_light_direction), 0.0, 1.0)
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
	return color * shadow_share * (vec3(1.0) - sun_shadow_tint.rgb);
}

// The part of a painted colour that shows even in the sun's shadow.
vec3 kept_in_shadow(vec3 color, float shadow_share) {
	return color - lit_by_sun(color, shadow_share);
}
