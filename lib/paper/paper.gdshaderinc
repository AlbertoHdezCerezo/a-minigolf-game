// What the shaders of paper things share: the light they stand in and how a sheet bends.
// Paper lives in a world of its own where one unit is one design pixel and z points at the
// player (FRONT-06). Its colours are plain numbers, on purpose: the Compatibility renderer shows
// what an unshaded shader gives as it is, so they are worked out as they are picked and match
// the design to the digit. Measured in Godot 4.8.

// Where the light comes from, across and up.
const vec2 LIGHT_FROM = vec2(-0.5, 0.87);
// Where a shadow falls for each unit a thing stands high, across and up.
const vec2 FALL = vec2(0.5, -0.75);

// A piece does not show past this plane of the stage: the way it faces, and how far that way it lies.
uniform vec4 hidden_past = vec4(0.0);

uniform vec3 lit_tint = vec3(1.0);
uniform vec3 shade_tint = vec3(1.0);

// The level's painted light with "up" turned to face the player: what faces them keeps its
// colour, what is turned away is lit or shaded by where it points (ART-01).
vec3 paper_light(vec3 normal) {
	float sideways = length(normal.xy);
	float lit = 1.0;
	if (sideways >= 0.001) {
		float turn = clamp(dot(normal.xy / sideways, normalize(LIGHT_FROM)), -1.0, 1.0);
		lit = 1.0 - acos(turn) / PI;
	}
	return mix(mix(shade_tint, lit_tint, lit), vec3(1.0), pow(clamp(abs(normal.z), 0.0, 1.0), 3.0));
}

// How far along its curl a point of a sheet is: below 0 it lies flat, at 1 it is the corner.
// `place` is 0 to 1 across and down the sheet; `curl` is a PaperCurl.
float along_curl(vec2 place, vec4 curl) {
	return (dot(place, curl.xy) - curl.z) / (1.0 - curl.z);
}

// How high a bent sheet stands at `place` (x), and how steep it is there, across and up it
// (yz). One corner peels, and the whole can be bowed, its two long sides up by `arch`.
vec3 bent(vec2 place, vec2 size, vec4 curl, float arch) {
	float along = max(along_curl(place, curl), 0.0);
	float steep = 2.0 * curl.w * along / (1.0 - curl.z);
	float across = 2.0 * place.x - 1.0;
	return vec3(
		curl.w * along * along + arch * across * across,
		steep * curl.x / size.x + 4.0 * arch * across / size.x,
		-steep * curl.y / size.y
	);
}

// The place of a point of a sheet, 0 to 1 across and down it, from its middle in pixels.
vec2 place_on(vec2 point, vec2 size) {
	return vec2(point.x / size.x + 0.5, 0.5 - point.y / size.y);
}

// `point`, given on a thing, on what that thing lies on: `ground` is where it lies (xy) and how
// it is turned there (cosine, sine), both times its scale there.
vec2 on_ground(vec2 point, vec4 ground) {
	return ground.xy + vec2(
		ground.z * point.x - ground.w * point.y, ground.w * point.x + ground.z * point.y
	);
}

// How a thing rises with the bend of what it lies on, in the thing's own units, as bent() gives.
vec3 bent_by_ground(vec2 point, vec4 ground, vec2 size, vec4 curl, float arch) {
	vec3 below = bent(place_on(on_ground(point, ground), size), size, curl, arch);
	float scale = length(ground.zw);
	vec2 turn = ground.zw / scale;
	return vec3(
		below.x / scale, turn.x * below.y + turn.y * below.z, -turn.y * below.y + turn.x * below.z
	);
}

// The distance from `point` to the edge of a box with round corners, negative inside.
float box_distance(vec2 point, vec2 half_size, float radius) {
	vec2 beyond = abs(point) - half_size + radius;
	return length(max(beyond, 0.0)) + min(max(beyond.x, beyond.y), 0.0) - radius;
}

// How much of a pixel lies inside an edge, from the distance to it.
float inside(float edge_distance) {
	return clamp(0.5 - edge_distance / max(fwidth(edge_distance), 0.0001), 0.0, 1.0);
}
