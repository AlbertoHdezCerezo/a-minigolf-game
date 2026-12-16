// #15 check 4: IN_SHADOW_PASS exists and is true only in the shadow pass (ARC-07).
// The wall cuts a hole in the camera pass only, so its shadow must stay whole.
shader_type spatial;
render_mode cull_disabled;

void fragment() {
	if (!IN_SHADOW_PASS && length(UV - 0.5) < 0.3) {
		discard;
	}
	ALBEDO = vec3(0.85);
}
