// The way to the camera from a point of a model, as a direction of that model: what the
// water moves its layers along, so one lies in front of another and none moves on screen.
// For a model that is not stretched.
vec3 water_toward_camera(mat4 modelview_matrix, mat4 projection_matrix, vec3 vertex) {
	// Every ray of an orthogonal camera runs along its axis.
	vec3 in_view = vec3(0.0, 0.0, 1.0);
	if (projection_matrix[3][3] != 1.0) {
		in_view = normalize(-(modelview_matrix * vec4(vertex, 1.0)).xyz);
	}
	return normalize(transpose(mat3(modelview_matrix)) * in_view);
}
