// The painted light of a biome (SCN-05, ART-01, REF-01): the colour of a surface comes from
// the way it points and from its height, not from a light. Every world shader includes this
// file, so the whole hole is lit the same way.
//
// A material has three colours: one for faces that point up, one for sides that face the
// sun and one for sides that face away. A side takes a colour between the last two by the
// angle between the way it faces and the sun. A sun that stands 22.5 degrees off the grid
// puts the four sides of a block on four even steps, so no two of them match. The sun is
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
// and in light() it adds sun_visibility() to DIFFUSE_LIGHT. In the open the two parts add
// up to the painted colour exactly; in the sun's shadow only the second one shows.
//
// Last, the fog (SCN-06): below a height the surface fades into the sky behind it.
//
//   float fog = fog_amount(world_height);
//   ALBEDO = out_of_fog(ALBEDO, fog);
//   EMISSION = into_fog(EMISSION, fog, SCREEN_UV, VIEWPORT_SIZE);
//
// It expects one directional light, the shadow caster of the level's sun: a second one would
// brighten the floors past their painted colour.
//
// BiomePalette writes the colours, BiomeAmbient the shadow's tone, BiomeDepth the depth's
// parameters, BiomeFog the fog's, BiomeSky the sky's and LevelSun the sun's (ARC-16).

#include "res://scenes/core/world/biome/sky_gradient.gdshaderinc"

// The tone of a floor in the sun's shadow. It multiplies the floor's colour.
global uniform vec4 ambient_shadow_tint : source_color;

// Where the level's sun stands: a vector of length 1 pointing at it. Its flat part picks the
// sides that are lit. The sun only casts shadows; a strength of 0 means no sun, or no
// visible shadows.
global uniform vec3 sun_direction;
global uniform float sun_shadow_strength;

// The blend of the blocks' sides into a deep colour as they go down. A strength of 0
// switches it off.
global uniform float depth_strength;
global uniform vec4 depth_color : source_color;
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
global uniform int sky_kind;
global uniform float sky_tilt_degrees;
global uniform float sky_curve;
global uniform float sky_repeats;
global uniform float sky_steps;
global uniform float sky_top_reach;
global uniform float sky_bottom_reach;
global uniform vec3 sky_disc_color;
global uniform float sky_disc_x;
global uniform float sky_disc_y;
global uniform float sky_disc_radius;
global uniform float sky_disc_softness;

// How much a face points up: 1 for a floor, 0 for a wall or a ceiling, between on a slope.
float facing_up(vec3 normal) {
	return clamp(normal.y, 0.0, 1.0);
}

// How late a slope takes the top colour as it flattens: higher gives a ramp more of its side
// colour, so it reads apart from the floor around it.
const float SLOPE_TOP_POWER = 3.0;
// How much of the deep colour a side in full light takes, for one in the shade taking all.
const float LIT_SIDE_DEPTH_SHARE = 0.7;

// How lit a side is: 1 when it faces the sun, 0 when it faces away, and in between by the
// angle between the two, so a round shape blends smoothly.
float side_light(vec3 normal) {
	vec2 flat_normal = normal.xz;
	float flat_length = length(flat_normal);
	vec2 flat_light = sun_direction.xz;
	float light_length = length(flat_light);
	// A face that points straight up or down has no side: it counts as shade. So does every
	// side under a sun straight overhead.
	if (flat_length < 0.001 || light_length < 0.001) {
		return 0.0;
	}
	float cosine = clamp(dot(flat_normal / flat_length, flat_light / light_length), -1.0, 1.0);
	float light = 1.0 - acos(cosine) / PI;
	// A face that points down goes to the shade colour the more it does, so the underside of
	// a round shape has no sudden edge.
	return normal.y < 0.0 ? light * flat_length : light;
}

// The colour of a face of a material with these three colours. A slope blends from its side
// colour to the top colour by how much it points up, cubed, so even a gentle ramp shows some
// of its side colour. The normal is in world space.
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
// already have their colours, and shadows drawn across them look rough.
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

// The sky behind a pixel of a screen of viewport_size pixels: the same sky the sky shader
// paints there, in its shape and with its disc.
vec3 sky_behind(vec2 screen_uv, vec2 viewport_size) {
	Sky sky = Sky(
			sky_bottom_color, sky_center_color, sky_top_color, sky_center_height,
			sky_kind, sky_tilt_degrees, sky_curve, sky_repeats, sky_steps,
			sky_top_reach, sky_bottom_reach,
			sky_disc_color, vec2(sky_disc_x, sky_disc_y), sky_disc_radius, sky_disc_softness);
	return sky_at(sky, screen_uv, viewport_size);
}

// The part of a surface that the sun's shadow takes away, thinned by the fog.
vec3 out_of_fog(vec3 lit, float fog) {
	return lit * (1.0 - fog);
}

// The part of a surface that always shows, faded into the sky behind it.
vec3 into_fog(vec3 kept, float fog, vec2 screen_uv, vec2 viewport_size) {
	// Out of the fog the sky behind is not worked out at all.
	if (fog <= 0.0) {
		return kept;
	}
	return mix(kept, sky_behind(screen_uv, viewport_size), fog);
}
