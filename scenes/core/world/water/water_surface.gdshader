// The surface of the water: a solid surface of the hole, so the sun's shadows fall on it
// and the fog takes it. It shows the hole reflected in it and what sank under it, both from
// the picture of the water's mirror (see Water), bent, and adds the band along the shore,
// which laps, and the rings of a splash.
//
// The reflections and the sun's shadows are one flat colour, the palette's colour of the
// reflections with a little of the water's in it: the same all over, and where the two lie
// over each other. Under a sun of less than full strength its shadows are fainter than the
// reflections. The foam and the rings are as bright on the dark water as on the rest.
//
// A splash also lifts the surface itself: a swell that bobs where the thing fell in and a
// low wave under each ring, lit on the side that faces the sun. Both die away
// with the splash, and with them the rings. What fell in moving sideways throws its waves
// ahead of it: they run further and stand higher that way, and stay as they are behind.
//
// The bend is a shift in where it reads the mirror's picture: level waves run down the
// screen and sway it left and right in soft curves, and the rings of a splash push what
// they pass outwards. Near the shore the shift fades out.
//
// Each cell of water says where its shore is: UV is the place in the cell (x to the east,
// y to the south), UV2.x its sides and corners that touch something else (the sides as
// GridSide's flags, then the corners clockwise from the north-east, as the next four bits)
// and UV2.y how far the shore is, in tiles, at each of its points.
shader_type spatial;
// The painted light replaces Godot's own ambient light and highlights, as on the floors.
render_mode unshaded;

#include "res://scenes/core/world/biome/painted_light.gdshaderinc"
#include "res://scenes/core/world/sun_shadow/sun_shadow.gdshaderinc"
#include "res://lib/occlusion/occlusion_cutout.gdshaderinc"
#include "res://scenes/core/world/hole_build/layer_focus.gdshaderinc"

global uniform vec4 water_color : source_color;
global uniform vec4 water_deep_color : source_color;
global uniform vec4 water_foam_color : source_color;
global uniform vec4 water_reflection_color : source_color;

// The picture of the water's mirror, as the camera sees the hole: red where the hole is
// reflected and green where something sank, each as strong as it shows.
uniform sampler2D mirror : source_color, repeat_disable, filter_linear;

// How much of the water's own colour covers its shadows, what it reflects and what sank in it.
uniform float cover : hint_range(0.0, 1.0) = 0.285;
// The width of the band along the shore, in tiles.
uniform float band_width = 0.09;
// How much of the band fades out towards the open water: 0 for a hard edge, 1 for a band
// that starts to fade at the shore itself.
uniform float band_fade : hint_range(0.0, 1.0) = 0.7;
// The band laps: its width swings by this share, this fast, and one swing is this many
// tiles long along the shore.
uniform float lap_strength : hint_range(0.0, 1.0) = 0.35;
uniform float lap_speed = 1.7;
uniform float lap_length = 1.6;
// How much of the foam's colour the band and the rings take: under 1, the water shows
// through them.
uniform float foam_opacity : hint_range(0.0, 1.0) = 0.7;
// How much wider the band gets where a wave of a splash reaches the shore, in tiles.
uniform float band_surge = 0.07;
// The water turns to its deep colour between these distances from the shore, in tiles,
// by this much.
uniform float deep_start = 0.2;
uniform float deep_end = 2.0;
uniform float deep_strength : hint_range(0.0, 1.0) = 0.45;
// How strong the bend is: 0 leaves what is behind the water as it is.
uniform float ripples : hint_range(0.0, 2.0) = 1.0;
// The bend is whole this far from the shore, in tiles.
uniform float calm_distance = 0.35;
// The level waves, as slices of the screen: how many fit in its height, how far one slides
// (in screens) and how fast.
uniform float slices = 60.0;
uniform float slide_distance = 0.0045;
uniform float slide_speed = 1.0;
// The rings of a splash (the material sets the first two, and WaterRingsFeedbackChannel
// reads them there to know when a splash is over): how many seconds apart they start, how
// long one lasts, how far it spreads at most (tiles) and how soon it slows down, its half
// width and how much thinner the next one is (tiles), how wide and how strong its push is,
// and how near the shore it shows (tiles).
uniform float ring_delay = 0.18;
uniform float ring_life = 1.5;
uniform float ring_reach = 1.5;
uniform float ring_slowing = 1.5;
uniform float ring_width = 0.016;
uniform float ring_thinning = 0.002;
uniform float push_width = 0.09;
uniform float push_strength = 0.3;
uniform float ring_shore_start = 0.02;
uniform float ring_shore_end = 0.12;

// The side of a tile, in the hole.
instance uniform float tile_size = 0.25;
// The layer of the hole the water is on.
instance uniform float layer = 0.0;
// The swell of a splash, in tiles: how high the wave under a ring is and how wide, how
// high the surface bobs where the thing fell in, how wide, how fast and how soon it stops.
uniform float wave_height = 0.035;
uniform float wave_width = 0.2;
uniform float source_height = 0.09;
uniform float source_width = 0.22;
uniform float source_speed = 16.0;
uniform float source_damping = 3.5;
// How much the side of a wave that faces the light takes of the foam's colour, and the
// other of the deep water's.
uniform float wave_shade : hint_range(0.0, 1.0) = 0.5;

// How much further a wave runs ahead of a splash that leans all the way, and how much
// higher it stands there; behind, it is the wave of a splash that does not lean.
uniform float heading_reach : hint_range(0.0, 0.9) = 0.45;
uniform float heading_height : hint_range(0.0, 1.0) = 0.6;

// How much of a wave the shore throws back: it comes back from the shore towards the open
// water, this much lower and fainter than it went. 0 for a shore that takes every wave.
uniform float echo_strength : hint_range(0.0, 1.0) = 0.6;

// The splash: where it is (x, z of the hole), how old, in seconds (no splash under 0), and
// how strong: 1 is the splash the numbers above describe.
instance uniform vec4 splash = vec4(0.0, 0.0, -1.0, 1.0);

// The way the thing that fell in was moving over the water (x, z of the hole): no length
// for a thing that fell straight down, 1 for the most a splash leans.
instance uniform vec2 splash_heading = vec2(0.0);

const int RINGS = 3;
// How far apart the two places are where the slope of a wave is measured, in tiles.
const float SLOPE_STEP = 0.02;

varying vec2 cell;
varying float shores;
varying float far_shore;
varying vec2 place;
// How far a tile to the east and a tile to the south reach on the screen.
varying vec2 east_on_screen;
varying vec2 south_on_screen;

vec2 on_screen(mat4 to_clip, vec3 vertex) {
	vec4 clip = to_clip * vec4(vertex, 1.0);
	return clip.xy / clip.w * 0.5;
}

// How far the nearest shore of a cell is from a place in it, in tiles: 1 when the cell
// has none.
float shore_distance(vec2 in_cell, float cell_shores) {
	int touched = int(round(cell_shores));
	float distance_to_shore = 1.0;
	if ((touched & 1) != 0) {
		distance_to_shore = min(distance_to_shore, in_cell.y);
	}
	if ((touched & 2) != 0) {
		distance_to_shore = min(distance_to_shore, 1.0 - in_cell.x);
	}
	if ((touched & 4) != 0) {
		distance_to_shore = min(distance_to_shore, 1.0 - in_cell.y);
	}
	if ((touched & 8) != 0) {
		distance_to_shore = min(distance_to_shore, in_cell.x);
	}
	if ((touched & 16) != 0) {
		distance_to_shore = min(distance_to_shore, length(vec2(1.0 - in_cell.x, in_cell.y)));
	}
	if ((touched & 32) != 0) {
		distance_to_shore = min(distance_to_shore, length(vec2(1.0) - in_cell));
	}
	if ((touched & 64) != 0) {
		distance_to_shore = min(distance_to_shore, length(vec2(in_cell.x, 1.0 - in_cell.y)));
	}
	if ((touched & 128) != 0) {
		distance_to_shore = min(distance_to_shore, length(in_cell));
	}
	return distance_to_shore;
}

// How far a ring has spread at its age, in tiles: fast at first, then slower and slower,
// never past its reach.
float ring_radius(float age) {
	return ring_reach * (1.0 - exp(-age * ring_slowing));
}

// How much of a ring is left at its age: it dies away, fast at first.
float ring_fade(float age) {
	float left = clamp(1.0 - age / ring_life, 0.0, 1.0);
	return left * left;
}

// How much the splash leans towards a place: 1 straight ahead of a splash that leans all
// the way, 0 beside it, behind it or round one that does not lean. It grows smoothly from
// the sides, so the wave keeps one round line.
float ahead(vec2 from_splash) {
	float away = length(from_splash);
	float lean = length(splash_heading);
	if (away < 0.0001 || lean < 0.0001) {
		return 0.0;
	}
	float facing = max(dot(from_splash / away, splash_heading / lean), 0.0);
	return lean * facing * facing;
}

// How far from the splash a place counts for its rings, in tiles: nearer ahead of a splash
// that leans, so the rings reach it sooner.
float ring_distance(vec2 from_splash) {
	return length(from_splash) / (1.0 + heading_reach * ahead(from_splash));
}

// How high the splash lifts the surface at a place, in tiles. The place is [param to_shore]
// tiles from the shore: a wave that reached the shore comes back over it, having gone
// to the shore and back.
float swell(vec2 from_splash, float to_shore) {
	if (splash.z < 0.0) {
		return 0.0;
	}
	float radius = length(from_splash);
	float ring_radius_here = ring_distance(from_splash);
	float lean = 1.0 + heading_height * ahead(from_splash);
	float source = cos(splash.z * source_speed) * exp(-splash.z * source_damping);
	float height = source_height * source * exp(-radius * radius / (source_width * source_width));
	for (int ring = 0; ring < RINGS; ring++) {
		float age = splash.z - float(ring) * ring_delay;
		if (age > 0.0) {
			float off = ring_radius_here - ring_radius(age);
			float back = off + 2.0 * to_shore;
			height += (
				wave_height * lean * ring_fade(age) * (
					exp(-off * off / (wave_width * wave_width))
					+ echo_strength * exp(-back * back / (wave_width * wave_width))
				)
			);
		}
	}
	return height * splash.w;
}

// What lies on the water at a place: the band of foam, how lit a wave is there (under 0 on
// its dark side) and the rings.
struct Wash {
	float band;
	float lit;
	float rings;
};

// The water with what lies on it.
vec3 washed_over(vec3 water, Wash wash) {
	vec3 foam = water_foam_color.rgb;
	water = mix(water, foam, wash.band);
	water = mix(water, foam, clamp(wash.lit, 0.0, 1.0));
	water = mix(water, water_deep_color.rgb, clamp(-wash.lit, 0.0, 1.0));
	return mix(water, foam, wash.rings);
}

void vertex() {
	cell = UV;
	shores = UV2.x;
	far_shore = UV2.y;
	place = VERTEX.xz;
	mat4 to_clip = PROJECTION_MATRIX * MODELVIEW_MATRIX;
	vec2 here = on_screen(to_clip, VERTEX);
	east_on_screen = on_screen(to_clip, VERTEX + vec3(tile_size, 0.0, 0.0)) - here;
	south_on_screen = on_screen(to_clip, VERTEX + vec3(0.0, 0.0, tile_size)) - here;
	// The shore holds the water still: no wave lifts it there.
	float calm = ripples * smoothstep(0.0, calm_distance, shore_distance(UV, UV2.x));
	VERTEX.y += swell((place - splash.xy) / tile_size, UV2.y) * calm * tile_size;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Water over a hidden ball opens as the blocks round it do.
	vec3 view_ray = occlusion_cutout_view_ray(INV_VIEW_MATRIX, PROJECTION_MATRIX, world);
	if (occlusion_cutout(world, view_ray, 0.0)) {
		discard;
	}
	float shore = shore_distance(cell, shores);
	vec2 from_splash = (place - splash.xy) / tile_size;
	float radius = length(from_splash);
	float ring_radius_here = ring_distance(from_splash);
	float lean = 1.0 + heading_height * ahead(from_splash);
	float rings = 0.0;
	float push = 0.0;
	for (int ring = 0; ring < RINGS; ring++) {
		float age = splash.z - float(ring) * ring_delay;
		if (splash.z < 0.0 || age <= 0.0) {
			continue;
		}
		float fade = ring_fade(age) * min(splash.w, 1.0) * lean;
		float off = ring_radius_here - ring_radius(age);
		float half_width = ring_width - float(ring) * ring_thinning;
		rings = max(rings, (1.0 - smoothstep(half_width * 0.5, half_width, abs(off))) * fade);
		// The same ring on its way back from the shore.
		float back = abs(off + 2.0 * far_shore);
		rings = max(
			rings, (1.0 - smoothstep(half_width * 0.5, half_width, back)) * fade * echo_strength
		);
		push += off / push_width * exp(-off * off / (push_width * push_width)) * fade;
	}
	float calm = ripples * smoothstep(0.0, calm_distance, shore);
	vec2 pushed = vec2(0.0);
	if (radius > 0.0001) {
		pushed = from_splash / radius * push * push_strength * splash.w * calm;
	}
	vec2 shift = east_on_screen * pushed.x + south_on_screen * pushed.y;
	float slice = SCREEN_UV.y * slices;
	float time = TIME * slide_speed;
	float slide = 0.6 * sin(slice * 1.7 + time * 1.9) + 0.4 * sin(slice * 0.53 - time * 1.2);
	shift.x += slide * slide_distance * calm;
	vec4 seen = texture(mirror, SCREEN_UV + shift);

	float deep = smoothstep(deep_start, deep_end, far_shore) * deep_strength;
	vec3 open_water = mix(water_color.rgb, water_deep_color.rgb, deep * cover);
	// The reflections and the sun's shadow are one flat tone, the same wherever they lie and
	// where they lie over each other.
	vec3 dark_water = mix(water_reflection_color.rgb, water_color.rgb, cover);
	vec3 sunlit = mix(open_water, dark_water, seen.r);
	// What sank shows in the dark tone, and darker than it where the water is dark already,
	// fainter as it goes down.
	vec3 sunk_in_dark = dark_water * ambient_shadow_tint.rgb;
	sunlit = mix(sunlit, mix(dark_water, sunk_in_dark, seen.r), seen.g);
	vec3 in_shadow = mix(dark_water, sunk_in_dark, seen.g);
	// The band breathes along the shore, and a wave that reaches it washes further in.
	float here = swell(from_splash, far_shore);
	float lap = sin(TIME * lap_speed + (place.x + place.y) / tile_size * TAU / lap_length);
	float surge = sqrt(clamp(here / wave_height, 0.0, 4.0)) * band_surge * ripples;
	float width = band_width * (1.0 + lap * lap_strength * ripples) + surge;
	float edge = fwidth(shore);
	float solid = width * (1.0 - band_fade);
	float band = (1.0 - smoothstep(solid - edge, width + edge, shore)) * foam_opacity;
	// A wave is lit where it climbs away from the sun, and dark on its other side. Under a
	// sun straight overhead it has no lit side.
	float sun_length = length(sun_direction.xz);
	vec2 to_sun = sun_length < 0.001 ? vec2(0.0) : sun_direction.xz / sun_length;
	float towards_light = swell(from_splash + to_sun * SLOPE_STEP, far_shore);
	float lit = (here - towards_light) / SLOPE_STEP * calm * wave_shade;
	float shown_rings = rings * smoothstep(ring_shore_start, ring_shore_end, shore);
	// The band counts twice, so its foam thins out softly towards the open water.
	Wash wash = Wash(band * max(cover, band), lit, shown_rings * foam_opacity);
	sunlit = washed_over(sunlit, wash);
	in_shadow = washed_over(in_shadow, wash);
	if (is_out_of_focus(layer, layer)) {
		sunlit = muted(sunlit);
		in_shadow = muted(in_shadow);
	}
	if (occlusion_cutout_covers(world, view_ray)) {
		sunlit = occlusion_cutout_shaded(sunlit);
		in_shadow = occlusion_cutout_shaded(in_shadow);
	}
	// The sun's shadow swaps one water for the other, so it never darkens a reflection twice.
	// The fog lies over both, as on a floor of the hole.
	float fog = fog_amount(world.y);
	vec3 taken = max(sunlit - in_shadow, vec3(0.0)) * sun_shadow_strength;
	float shaded = 1.0 - in_sun(world, vec3(0.0, 1.0, 0.0));
	ALBEDO = into_fog(sunlit - taken * shaded, fog, SCREEN_UV, VIEWPORT_SIZE);
}
