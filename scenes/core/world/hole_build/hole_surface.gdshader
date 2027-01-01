// A surface of the hole in the biome's colours for its material, lit by the biome's painted
// light and faded into the fog below (ART-01, SCN-06). See painted_light.gdshaderinc for how
// the light works.
shader_type spatial;
// The painted light replaces Godot's own ambient light and highlights. Both sides are drawn,
// so a block opened by an occlusion cutout is filled, not seen through (SCN-07).
render_mode unshaded, cull_disabled;

#include "res://scenes/core/world/biome/painted_light.gdshaderinc"
#include "res://scenes/core/world/sun_shadow/sun_shadow.gdshaderinc"
#include "res://lib/occlusion/occlusion_cutout.gdshaderinc"
#include "res://scenes/core/world/hole_build/layer_focus.gdshaderinc"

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

// How much nearer the camera the back of a face counts while a cutout is open, in metres.
const float FILL_STEP = 0.00002;

// How whole this part of the hole stays in the cutout: CUSTOM0.x holds the number of the part.
varying flat float kept;
// The lowest and the highest layer the part stands on, from the rest of CUSTOM0.
varying flat vec2 on_layers;

// The inside of a block stands exactly where the border walls beside it do: counted a little
// nearer, along the view, the filling hides them and moves nowhere on the screen.
void vertex() {
	kept = occlusion_cutout_kept(CUSTOM0.x);
	on_layers = CUSTOM0.yz;
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to_camera = PROJECTION_MATRIX[3][3] == 1.0 ? vec3(0.0, 0.0, 1.0) : normalize(-seen);
	bool is_back = dot(mat3(MODELVIEW_MATRIX) * NORMAL, to_camera) < 0.0;
	float nearer = cutout.w > 0.0 && is_back ? FILL_STEP : 0.0;
	POSITION = PROJECTION_MATRIX * vec4(seen + to_camera * nearer, 1.0);
}

void fragment() {
	// NORMAL and VERTEX are relative to the camera here; the light is fixed in the world.
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float world_height = world.y;
	// Whatever must stay visible shows through this surface (SCN-07). Its shadow stays whole.
	vec3 view_ray = occlusion_cutout_view_ray(INV_VIEW_MATRIX, PROJECTION_MATRIX, world);
	if (occlusion_cutout(world, view_ray, kept)) {
		discard;
	}
	bool is_in_opening = occlusion_cutout_covers(world, view_ray);
	// The back of a face there is the inside of a block that was cut.
	bool is_filled = is_in_opening && !FRONT_FACING;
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
	if (is_filled) {
		color = surface == WALL ? wall_shade_color.rgb : ground_shade_color.rgb;
	}
	if (is_out_of_focus(on_layers.x, on_layers.y)) {
		color = muted(color);
	}
	if (is_in_opening) {
		color = occlusion_cutout_shaded(color);
	}
	// Shadows fall on what the ball rolls on and the blocks' tops, never on a border wall:
	// a patch of shadow on a wall's top reads as a stain.
	float shadow_share = surface == WALL || is_filled ? 0.0 : sun_shadow_share(world_normal);
	float fog = is_filled ? 0.0 : fog_amount(world_height);
	float shaded = 1.0 - in_sun(world, world_normal);
	ALBEDO = into_fog(shadowed(color, shadow_share * shaded), fog, SCREEN_UV, VIEWPORT_SIZE);
}
