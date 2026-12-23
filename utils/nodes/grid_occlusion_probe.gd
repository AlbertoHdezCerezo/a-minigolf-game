class_name GridOcclusionProbe
extends OcclusionProbe
## An OcclusionProbe that asks a grid, not the physics: with an OcclusionGrid of what
## stands on each cell, the lines from the target to the camera are walked cell by cell.
## What the target stands on is never in its way, so a wall of its own tile does not open
## a cutout, however the ground slopes. Without a grid it casts rays, as its parent does:
## it is the grid or the rays, never both, so a hole with a grid holds nothing else that
## could hide the target.
##
## [codeblock]
## probe.grid = course.occlusion_grid
## probe.grid_space = course   # the grid's heights and cells are the course's own
## [/codeblock]

## What stands where. Null asks the physics instead.
var grid: OcclusionGrid
## The node whose space the grid is in. Null means the world's.
var grid_space: Node3D


func _find_is_hidden() -> bool:
	if grid == null:
		return super()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false
	var into_grid := Transform3D.IDENTITY
	if is_instance_valid(grid_space):
		into_grid = grid_space.global_transform.affine_inverse()
	var view: Basis = camera.global_basis
	var radius: float = get_target_radius()
	var centre: Vector3 = global_position
	var own_piece: int = grid.piece_under(into_grid * centre)
	var top: float = (into_grid * (centre + Vector3.UP * radius)).y
	for sample: Vector2 in _SAMPLES:
		var point: Vector3 = centre + (view.x * sample.x + view.y * sample.y) * radius
		var towards: Vector3 = into_grid.basis * _towards(camera, point)
		if grid.hides(into_grid * point, towards, top, own_piece):
			return true
	return false


# The direction from [param point] to the camera.
func _towards(camera: Camera3D, point: Vector3) -> Vector3:
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		# Every line of sight of an orthogonal camera runs along its axis.
		return camera.global_basis.z
	# The line is not cut short at the camera: nothing stands behind a camera that looks
	# down on a hole.
	return (camera.global_position - point).normalized()
