class_name OcclusionProbe
extends Node3D
## Tells whether its parent is hidden from the camera, even in part. Add it as a child of
## anything that must know it: an OcclusionCutout opens while its probe says so. SCN-07,
## ARC-07.
##
## It takes its size from [member target], what the player must see, as a sphere round it:
## the parent needs to know nothing about the probe. Each physics step it casts rays from the
## camera to the sphere's centre, where the probe is, and to four points of its rim, against
## the physics bodies on [member occluder_mask]. Only what is higher than
## the top of the target hides it: the floor it stands on and the low kerbs beside it do not.
## Without a camera nothing looks at the target, so it is not hidden.

## The target got hidden from the camera, or shows again.
signal hidden_changed(is_hidden: bool)

# Where the rays end on the target, across the view: its centre and four points of its rim.
const _SAMPLES: Array[Vector2] = [
	Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN
]

## What must stay visible: the probe takes its size from it. Without one, the target is a
## point where the probe is.
@export var target: VisualInstance3D
## The physics layers of what can hide the target. Leave out the target's own body.
@export_flags_3d_physics var occluder_mask: int = 0xFFFFFFFF

## Whether something hides the target from the camera now. Read it; the probe writes it.
var is_hidden: bool = false:
	set(value):
		if value == is_hidden:
			return
		is_hidden = value
		hidden_changed.emit(is_hidden)

var _ray := PhysicsRayQueryParameters3D.new()


func _physics_process(_delta: float) -> void:
	is_hidden = _find_is_hidden()


## Radius of the sphere round the target: half of its longest side. The rim rays end this
## far from the centre, and the target's top is this high above it.
func get_target_radius() -> float:
	if target == null:
		return 0.0
	var size: Vector3 = target.get_aabb().size * target.global_basis.get_scale()
	return size[size.max_axis_index()] * 0.5


func _find_is_hidden() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var view: Basis = camera.global_basis
	var centre: Vector3 = global_position
	var radius: float = get_target_radius()
	var top: float = centre.y + radius
	_ray.collision_mask = occluder_mask
	for sample: Vector2 in _SAMPLES:
		var point: Vector3 = centre + (view.x * sample.x + view.y * sample.y) * radius
		_ray.to = point
		_ray.from = _ray_start(camera, point)
		var hit: Dictionary = space.intersect_ray(_ray)
		if not hit.is_empty():
			var at: Vector3 = hit["position"]
			if at.y > top:
				return true
	return false


# Where the camera's ray to [param point] starts.
func _ray_start(camera: Camera3D, point: Vector3) -> Vector3:
	if camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		return camera.global_position
	# Every ray of an orthogonal camera runs along its axis.
	var axis: Vector3 = camera.global_basis.z
	return point + axis * (camera.global_position - point).dot(axis)
