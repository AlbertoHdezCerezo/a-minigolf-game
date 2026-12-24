// The reflection of the hole in the water, for the water's mirror (see Water): the hole
// drawn again upside down under the water, as the camera of the game sees it. It is given
// the hole's own meshes and turns each over at the height of the water. It writes how
// strongly the water reflects to the red of the mirror's picture, and the surface
// (water_surface.gdshader) paints it from there, bent by its waves. A thing that moves
// over the hole is reflected the same way, from where it is.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// The height of the water, in the hole.
instance uniform float water_height = 0.0;
// How much longer than what it shows the reflection is.
uniform float stretch = 1.5;
// The reflection fades into the water between these depths, by this much.
uniform float fade_start = 0.3;
uniform float fade_end = 1.125;
uniform float fade_strength = 0.6;

// Where a thing that moves over the hole is, for the reflection of one: its mesh is drawn
// from here, not from where the hole starts.
instance uniform vec3 moved = vec3(0.0);

varying float depth;

void vertex() {
	vec3 shown = VERTEX + moved;
	depth = (shown.y - water_height) * stretch;
	VERTEX = vec3(shown.x, water_height - depth, shown.z);
}

void fragment() {
	// What lies under the water is not reflected in it.
	if (depth < 0.0) {
		discard;
	}
	float fade = smoothstep(fade_start, fade_end, depth) * fade_strength;
	ALBEDO = vec3(1.0 - fade, 0.0, 0.0);
}
