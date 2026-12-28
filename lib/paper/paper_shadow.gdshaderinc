// The body of the shadow shaders: see paper_shadow.gdshader (FRONT-06). With
// TURNS defined it turns over the wire with the cover it falls on, with STRIP it bends with a strip.

#include "paper.gdshaderinc"
#ifdef TURNS
#include "notebook/turn.gdshaderinc"
#endif
#ifdef STRIP
#include "strip/strip.gdshaderinc"
#endif

// Where a shadow falls for each unit a thing stands high, across and up.
const vec2 FALL = vec2(0.5, -0.75);
// A shadow softens a little with the height it falls from.
const float SOFTER_WITH_HEIGHT = 0.015;
// How often the height is looked up where the shadow came from.
const int LOOKUPS = 4;

uniform vec4 shadow_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float strength = 0.4;
uniform float blur = 0.5;

// The sheet it is of: its size, its corners, how high it stands and how it bends.
uniform vec2 sheet_size = vec2(100.0);
uniform float corner_radius = 0.0;
uniform float lift = 1.0;
uniform vec4 curl = vec4(0.5, 0.5, 0.5, 0.0);
uniform float arch = 0.0;

// What hangs over its edge: its middle and size on the sheet, how it is turned there (cosine,
// sine), its corners, its curl and how high it stands. No size: nothing hangs.
uniform vec4 hanging = vec4(0.0);
uniform vec2 hanging_turn = vec2(1.0, 0.0);
uniform float hanging_radius = 0.0;
uniform vec4 hanging_curl = vec4(0.5, 0.5, 0.5, 0.0);
uniform float hanging_lift = 0.0;

// What it falls on, as in the sheet's shader. Past its edge there is no shadow.
uniform bool has_ground = false;
uniform vec4 ground = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec2 ground_size = vec2(1.0);
uniform vec4 ground_curl = vec4(0.5, 0.5, 0.5, 0.0);
uniform float ground_arch = 0.0;

varying vec2 point;
varying float past;

void vertex() {
	point = VERTEX.xy;
#ifdef TURNS
	turn_over_the_wire(VERTEX, NORMAL, vec3(0.0));
#elif defined(STRIP)
	lie_on_the_strip(VERTEX, NORMAL);
#else
	VERTEX.z += bent_by_ground(point, ground, ground_size, ground_curl, ground_arch).x;
#endif
	past = dot((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, hidden_past.xyz) - hidden_past.w;
}

// How high a sheet stands at `at`. Past its edge it goes on a little, for the shadow's own.
float height_at(vec2 at, vec2 size, vec4 bend, float bow) {
	float along = clamp(along_curl(place_on(at, size), bend), 0.0, 1.1);
	float across = 2.0 * at.x / size.x;
	return bend.w * along * along + bow * min(across * across, 1.6);
}

float darkness(float edge_distance, float height) {
	float softness = blur + SOFTER_WITH_HEIGHT * height;
	return 1.0 - smoothstep(-1.0, 1.0, edge_distance / softness);
}

void fragment() {
	if (past > 0.0) {
		discard;
	}
	float height = lift;
	for (int lookup = 0; lookup < LOOKUPS; lookup++) {
		height = lift + height_at(point - FALL * height, sheet_size, curl, arch);
	}
	float dark = darkness(
		box_distance(point - FALL * height, sheet_size / 2.0, corner_radius), height
	);
	if (hanging.z > 0.0) {
		float hanging_height = 0.0;
		vec2 on_hanging = vec2(0.0);
		for (int lookup = 0; lookup < LOOKUPS; lookup++) {
			vec2 from = point - FALL * hanging_height;
			vec2 offset = from - hanging.xy;
			on_hanging = vec2(
				hanging_turn.x * offset.x + hanging_turn.y * offset.y,
				-hanging_turn.y * offset.x + hanging_turn.x * offset.y
			);
			hanging_height = lift + height_at(from, sheet_size, curl, arch);
			hanging_height += hanging_lift + height_at(on_hanging, hanging.zw, hanging_curl, 0.0);
		}
		float edge = box_distance(on_hanging, hanging.zw / 2.0, hanging_radius);
		dark = max(dark, darkness(edge, hanging_height));
	}
	if (has_ground) {
		dark *= inside(box_distance(on_ground(point, ground), ground_size / 2.0, 2.0));
	}
	ALBEDO = shadow_color.rgb;
	ALPHA = dark * strength;
}
