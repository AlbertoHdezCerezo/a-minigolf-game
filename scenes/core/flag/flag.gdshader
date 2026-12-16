// The flag's cloth in the biome's flag colour, bright whichever way it faces, turned to the wind
// and waving in it (ART-01, ARC-05). The mesh is a plane facing +z with its pole edge at x = 0:
// UV.x is 0 at the pole and 1 at the free edge, where the cloth narrows to a point.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://scenes/core/biome/painted_light.gdshaderinc"

global uniform vec4 flag_color : source_color;
// Where the wind blows, flat on the ground, and how hard: 0 is still, 1 is a steady breeze.
global uniform vec3 wind_direction;
global uniform float wind_strength;

// Waves along the cloth, how fast they travel, and how far the free edge swings, in metres.
uniform float wave_frequency = 12.0;
uniform float wave_speed = 6.0;
uniform float wave_amplitude = 0.006;

void vertex() {
	float from_pole = UV.x;
	float phase = from_pole * wave_frequency - TIME * wave_speed;
	// A pennant: full height at the pole, a point at the free edge.
	VERTEX.y *= 1.0 - from_pole;
	float swing = wave_amplitude * wind_strength * from_pole;
	VERTEX.z += sin(phase) * swing;

	// Turn the cloth round the pole so its free edge points down the wind.
	vec3 wind_local = (inverse(MODEL_MATRIX) * vec4(wind_direction, 0.0)).xyz;
	vec2 towards = length(wind_local.xz) > 0.0001 ? normalize(wind_local.xz) : vec2(1.0, 0.0);
	mat2 turn = mat2(vec2(towards.x, towards.y), vec2(-towards.y, towards.x));
	VERTEX.xz = turn * VERTEX.xz;
}

void fragment() {
	float world_height = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	// The one saturated colour of the hole (ART-01): the cloth takes the tone of the faces in
	// full light whichever way it turns, and no shadows, so the target always stands out.
	vec3 color = flag_color.rgb * ambient_top_tint.rgb;
	float fog = fog_amount(world_height);
	ALBEDO = into_fog(color, fog, SCREEN_UV);
}
