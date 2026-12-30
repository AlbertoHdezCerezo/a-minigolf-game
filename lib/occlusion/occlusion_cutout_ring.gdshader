// The ring round an occlusion cutout's opening and the glow just inside it, drawn on a flat
// square lying on the ground: the Ring of occlusion_cutout.tscn. It is drawn over
// everything, so the ring is whole whatever stands in front of it or behind it.
// OcclusionCutoutRing sets the parameters (SCN-07, ARC-07).
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;

// The ring's colour, with its opacity as alpha.
uniform vec4 ring_color : source_color = vec4(1.0);
// From the centre (0) to the ring's outer edge (1): where the ring starts.
uniform float ring_start : hint_range(0.0, 1.0) = 0.97;
// From the centre (0) to the ring's outer edge (1): where the glow starts.
uniform float glow_start : hint_range(0.0, 1.0) = 0.8;
// The glow's colour, with its opacity where it meets the ring as alpha.
uniform vec4 glow_color : source_color = vec4(1.0, 1.0, 1.0, 0.45);

void fragment() {
	float from_centre = distance(UV, vec2(0.5)) * 2.0;
	if (from_centre > 1.0) {
		discard;
	}
	ALBEDO = ring_color.rgb;
	ALPHA = ring_color.a;
	if (from_centre < ring_start) {
		// An edge of no width would leave smoothstep undefined.
		float glow_end = max(ring_start, glow_start + 0.0001);
		ALBEDO = glow_color.rgb;
		ALPHA = glow_color.a * smoothstep(glow_start, glow_end, from_centre);
	}
}
