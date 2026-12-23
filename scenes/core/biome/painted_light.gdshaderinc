// The painted light of a biome (SCN-05, ART-01, REF-01): the colour of a surface comes from
// the way it points and from its height, not from a light. Every world shader includes this
// file, so the whole hole is lit the same way.
//
// A material has three colours: one for faces that point up, one for sides that face the
// light and one for sides that face away. A side takes a colour between the last two by the
// angle between the way it faces and the light. The light stands 22.5 degrees off the grid, so
// the four sides of a block land on four even steps and no two of them match. The light is
// fixed in the world: turning the view changes no colour.
//
// A surface shader uses it in three steps:
//
//   vec3 colour = painted(top, lit, shade, world_normal);          // the colour by direction
//   colour = deepened(colour, world_normal, world_height);        // sides only, by depth
//   float share = sun_shadow_share(world_normal);                  // floors only
//   ALBEDO = lit_by_sun(colour, share);       // the part the sun's shadow takes away
//   EMISSION = kept_in_shadow(colour, share); // the part that always shows
//
// and in light() it adds the sun's shadow to DIFFUSE_LIGHT. In the open the two parts add
// up to the painted colour exactly; in the sun's shadow only the second one shows.
//
// Last, the fog (SCN-06): below a height the surface fades into the sky behind it.
//
//   float fog = fog_amount(world_height);
//   ALBEDO = out_of_fog(ALBEDO, fog);
//   EMISSION = into_fog(EMISSION, fog, SCREEN_UV);
//
// It expects one directional light, the biome's sun: a second one would brighten the floors
// past their painted colour.
//
// BiomeAmbient writes the light's direction, BiomeDepth the depth's parameters, BiomeSun the
// sun's, BiomeFog the fog's and BiomeSky the sky's (ARC-16).

#include "res://scenes/core/biome/sky_gradient.gdshaderinc"

// Where the painted light comes from, flat on the ground (x, z), length 1.
global uniform vec2 ambient_light_direction;

// The blend of the blocks' sides into a deep colour as they go down. A strength of 0
// switches it off.
global uniform float depth_strength;
global uniform vec4 depth_color : source_color;
global uniform float depth_top_height;
global uniform float depth_distance;

// The sun only casts shadows. A strength of 0 means no sun, or no visible shadows.
global uniform vec4 sun_shadow_tint : source_color;
global uniform float sun_shadow_strength;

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
global uniform float sky_roundness;

// How much a face points up: 1 for a floor, 0 for a wall or a ceiling, between on a slope.
float facing_up(vec3 normal) {
	return clamp(normal.y, 0.0, 1.0);
}

// How fast a slope takes the top colour as it flattens: higher keeps a gentle ramp closer to
// the colour of the floor.
const float SLOPE_TOP_POWER = 3.0;
// How much of the deep colour a side in full light takes, for one in the shade taking all.
const float LIT_SIDE_DEPTH_SHARE = 0.7;

// How lit a side is: 1 when it faces the light, 0 when it faces away, and in between by the
// angle between the two, so a round shape blends smoothly.
float side_light(vec3 normal) {
	vec2 flat_normal = normal.xz;
	float flat_length = length(flat_normal);
	// A face that points straight up or down has no side: it counts as shade.
	if (flat_length < 0.001) {
		return 0.0;
	}
	float cosine = clamp(dot(flat_normal / flat_length, ambient_light_direction), -1.0, 1.0);
	float light = 1.0 - acos(cosine) / PI;
	// A face that points down goes to the shade colour the more it does, so the underside of
	// a round shape has no sudden edge.
	return normal.y < 0.0 ? light * flat_length : light;
}

// The colour of a face of a material with these three colours. A slope blends from its side
// colour to the top colour by how much it points up, cubed, so a gentle ramp stays close to
// the colour of the floor.
vec3 painted(vec3 top, vec3 lit, vec3 shade, vec3 normal) {
	vec3 side = mix(shade, lit, side_light(normal));
	float up = facing_up(normal);
	return mix(side, top, pow(up, SLOPE_TOP_POWER));
}

// A side blended into the deep colour by how far down it is: nothing at the depth's top and
// above, the most at its bottom and below, eased, and a little less on the lit sides. Faces
// that point up keep their colour.
vec3 deepened(vec3 color, vec3 normal, float height) {
	float depth = clamp((depth_top_height - height) / depth_distance, 0.0, 1.0);
	float amount = smoothstep(0.0, 1.0, depth) * depth_strength;
	amount *= (1.0 - facing_up(normal)) * mix(1.0, LIT_SIDE_DEPTH_SHARE, side_light(normal));
	return mix(color, depth_color.rgb, amount);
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

// How deep a point is in the fog: 0 above it, 1 where it is complete, eased in between so the
// fade has no visible start or end.
float fog_amount(float height) {
	float depth = (fog_top - height) / max(fog_top - fog_bottom, 0.001);
	return smoothstep(0.0, 1.0, depth) * fog_strength;
}

// The sky behind a pixel: the same gradient the sky shader paints there.
vec3 sky_behind(vec2 screen_uv) {
	return sky_at(
			sky_bottom_color, sky_center_color, sky_top_color,
			sky_center_height, sky_roundness, screen_uv);
}

// The part of a surface that the sun's shadow takes away, thinned by the fog.
vec3 out_of_fog(vec3 lit, float fog) {
	return lit * (1.0 - fog);
}

// The part of a surface that always shows, faded into the sky behind it.
vec3 into_fog(vec3 kept, float fog, vec2 screen_uv) {
	return mix(kept, sky_behind(screen_uv), fog);
}
