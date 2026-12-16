// #15 check 1: the ambient light comes from a custom sky shader (ARC-04, ARC-16).
// The background is blue; the pass that builds the ambient cubemap sees red.
// A grey surface in shade that looks red means the ambient light reads AT_CUBEMAP_PASS.
shader_type sky;

void sky() {
	COLOR = AT_CUBEMAP_PASS ? vec3(1.0, 0.0, 0.0) : vec3(0.15, 0.3, 0.8);
}
