class_name ScreenProjection
extends RefCounted
## Converts between points on the screen and points in the world, as a camera sees them.
## The camera must not be physics interpolated, or it answers from where it was a tick ago.
## SHOT-07, ARC-12.


## Returns where [param screen_position], in the pixels of [param camera]'s viewport, lands
## on the horizontal plane at [param height]. A view along the plane never meets it: the
## point on the camera is returned.
static func screen_to_world(camera: Camera3D, screen_position: Vector2, height: float) -> Vector3:
	var origin: Vector3 = camera.project_ray_origin(screen_position)
	var direction: Vector3 = camera.project_ray_normal(screen_position)
	var hit: Variant = Plane(Vector3.UP, height).intersects_ray(origin, direction)
	if hit is Vector3:
		var point: Vector3 = hit
		return point
	return origin


## Returns where [param world_position] shows on the screen, in the pixels of
## [param camera]'s viewport.
static func world_to_screen(camera: Camera3D, world_position: Vector3) -> Vector2:
	return camera.unproject_position(world_position)
