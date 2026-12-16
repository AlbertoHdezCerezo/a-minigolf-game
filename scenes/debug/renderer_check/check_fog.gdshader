// #15 check 3: the FOG output of a spatial shader works (ARC-04, ARC-16).
// Height fog: full fog colour at the floor, none from fog_top up.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.9);
uniform vec3 fog_color : source_color = vec3(0.0, 1.0, 0.0);
uniform float fog_top = 1.5;

varying float world_height;

void vertex() {
	world_height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	ALBEDO = base_color;
	FOG = vec4(fog_color, 1.0 - smoothstep(0.0, fog_top, world_height));
}
