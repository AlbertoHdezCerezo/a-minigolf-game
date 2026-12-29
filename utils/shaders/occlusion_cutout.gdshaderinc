// Tells a surface where to open, so what an occlusion cutout keeps visible shows through it.
// Include it in any surface that may stand in front of something the player must see
// (SCN-07, ARC-07), and draw both of its sides, so a cut block shows its inside, not the sky:
//
//   render_mode cull_disabled;
//   ...
//   vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
//   vec3 view_ray = occlusion_cutout_view_ray(INV_VIEW_MATRIX, PROJECTION_MATRIX, world);
//   if (!IN_SHADOW_PASS && occlusion_cutout(world, view_ray)) {
//       discard;   // the shadow pass skips the cut, so shadows stay whole
//   }
//   if (occlusion_cutout_covers(world, view_ray)) {
//       colour = occlusion_cutout_shaded(colour);   // what is seen through the opening
//   }
//
// Blocks are hollow. Where the opening shows the back of a face (!FRONT_FACING), it shows the
// inside of a block it cut: paint it in one flat colour and the block looks solid.
//
// The cut is measured on the ground: a surface opens where it hides the ground within the
// cutout's radius of the target. A tall block in front loses only the part that covers the
// target's surroundings, and the opening is a circle lying on the floor.
// OcclusionCutoutParameters writes the parameters (ARC-16); OcclusionCutout keeps the radius
// at 0 while nothing hides its target, and draws the ring round the opening itself.

global uniform vec4 cutout; // xyz: the target's place in the world, w: radius (0 = closed)
// The height in the world above which surfaces are cut: the top of the target.
global uniform float cutout_min_height;
// The tone laid over what is seen through the opening, and how much of it (alpha).
global uniform vec4 cutout_shade : source_color;

// The direction, in the world, in which the camera sees the point at world_position.
vec3 occlusion_cutout_view_ray(mat4 inv_view_matrix, mat4 projection_matrix, vec3 world_position) {
	// Every ray of an orthogonal camera runs along its axis.
	if (projection_matrix[3][3] == 1.0) {
		return -normalize(inv_view_matrix[2].xyz);
	}
	return normalize(world_position - inv_view_matrix[3].xyz);
}

// Whether the camera sees world_position, along view_ray, through the opening.
bool occlusion_cutout_covers(vec3 world_position, vec3 view_ray) {
	// A camera that doesn't look down sees no ground to keep visible.
	if (cutout.w <= 0.0 || view_ray.y > -0.0001) {
		return false;
	}
	vec3 ground = world_position + view_ray * ((cutout.y - world_position.y) / view_ray.y);
	return distance(ground.xz, cutout.xz) < cutout.w;
}

// The colour of a surface seen through the opening.
vec3 occlusion_cutout_shaded(vec3 color) {
	return mix(color, cutout_shade.rgb, cutout_shade.a);
}

// Whether the surface at world_position, seen along view_ray, must be cut away: it is in
// front of the target and higher than its top, so the floor it stands on and the low kerbs
// beside it stay, and the ray that sees it goes on to meet the target's own height inside
// the radius.
bool occlusion_cutout(vec3 world_position, vec3 view_ray) {
	if (world_position.y <= cutout_min_height) {
		return false;
	}
	if (dot(world_position - cutout.xyz, view_ray) > 0.0) {
		return false; // behind the target
	}
	return occlusion_cutout_covers(world_position, view_ray);
}
