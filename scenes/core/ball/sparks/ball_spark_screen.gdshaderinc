// What the drops and the flash of a burst share: both are drawn flat to the screen on the hit.

// How far towards the camera the burst is drawn, so the ball at the hit never hides it.
uniform float lift = 0.05;

float ease_out(float t) {
	return 1.0 - pow(1.0 - t, 3.0);
}

// The hit as the camera sees it, lifted towards it. The node sits on the hit.
vec3 hit_on_screen(mat4 view_matrix, mat4 model_matrix) {
	vec3 hit_view = (view_matrix * vec4(model_matrix[3].xyz, 1.0)).xyz;
	return hit_view + vec3(0.0, 0.0, lift);
}

// How much of a pixel a shape covers, from the pixel's distance to the shape's edge (below zero
// inside it) and how much that distance changes over one pixel.
float coverage(float distance, float pixel) {
	return 1.0 - smoothstep(-pixel, pixel, distance);
}
