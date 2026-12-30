class_name OcclusionProbe
extends Node3D
## Tells whether its target is hidden from the camera, even in part: an OcclusionCutout opens
## while its probe says so. SCN-07, ARC-07.
##
## It can be anywhere in the tree: it takes its place and its size from [member target], what
## the player must see, as a sphere round it, and the target needs to know nothing about the
## probe. Each physics step it casts rays from the camera to the sphere's centre and to four
## points of its rim, against the physics bodies on [member occluder_mask]. Only what is
## higher than the top of the target hides it, so the floor under the target does not. Nor
## does a low wall beside it, one that stands on a floor no higher than that, unless it covers
## the target's centre.
## Without a camera nothing looks at the target, so it is not hidden; nor is one that is not
## shown. A target shown away from its [member place] is still watched there.

## The target got hidden from the camera, or shows again.
signal hidden_changed(is_hidden: bool)

# Where the rays end on the target, across the view: its centre and four points of its rim.
const _SAMPLES: Array[Vector2] = [
	Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN
]
# How far past the face of a wall a ray is taken up again: inside the wall, over its floor.
const _PAST_FACE: float = 0.001

## What must stay visible: nothing hides it while it is not shown itself. Without one, the
## target is a point where the probe is.
@export var target: VisualInstance3D
## What the target belongs to, when it may be shown away from its place for a while: the probe
## watches that place. Without one, it watches where the target is.
@export var place: Node3D
## The physics layers of what can hide the target. Leave out the target's own body.
@export_flags_3d_physics var occluder_mask: int = 0xFFFFFFFF
## The physics layers of the floors and the blocks under them. What is on none of them is a
## wall that stands on a floor.
@export_flags_3d_physics var floor_mask: int = 0xFFFFFFFF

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


## The points of the target it casts its rays to, as [param camera] sees it: its centre, then
## four of its rim.
func get_points(camera: Camera3D) -> PackedVector3Array:
	var centre: Vector3 = _get_watched().global_position
	var radius: float = get_target_radius()
	var view: Basis = camera.global_basis
	var points := PackedVector3Array()
	for sample: Vector2 in _SAMPLES:
		points.append(centre + (view.x * sample.x + view.y * sample.y) * radius)
	return points


## Forgets what it saw: the target counts as in view until the next physics step looks again.
func forget() -> void:
	is_hidden = false


## Where the centre of the target is drawn, which under physics interpolation is behind where
## it is.
func get_drawn_centre() -> Vector3:
	return _get_watched().get_global_transform_interpolated().origin


func _get_watched() -> Node3D:
	if place != null:
		return place
	return target if target != null else self


func _find_is_hidden() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or (target != null and not target.is_visible_in_tree()):
		return false
	var points: PackedVector3Array = get_points(camera)
	var top: float = points[0].y + get_target_radius()
	for index: int in points.size():
		var point: Vector3 = points[index]
		if _is_covered(_ray_start(camera, point), point, top, index == 0):
			return true
	return false


# Whether something higher than [param top] stands on the way from [param start] to
# [param point]. Unless [param with_low_walls], the way goes on through a wall whose floor is
# not that high.
func _is_covered(start: Vector3, point: Vector3, top: float, with_low_walls: bool) -> bool:
	var from: Vector3 = start
	while true:
		var hit: Dictionary = _cast(from, point, occluder_mask)
		if hit.is_empty():
			return false
		var at: Vector3 = hit["position"]
		if at.y <= top:
			return false
		var body: RID = hit["rid"]
		var is_floor: bool = PhysicsServer3D.body_get_collision_layer(body) & floor_mask != 0
		from = at.move_toward(point, _PAST_FACE)
		if with_low_walls or is_floor or _is_floor_over(from, top):
			return true
	return false


# Whether there is a floor under [param place] that is higher than [param height].
func _is_floor_over(place: Vector3, height: float) -> bool:
	return not _cast(place, Vector3(place.x, height, place.z), floor_mask).is_empty()


# What a ray meets first between two points on the layers of [param mask].
func _cast(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	_ray.from = from
	_ray.to = to
	_ray.collision_mask = mask
	return get_world_3d().direct_space_state.intersect_ray(_ray)


# Where the camera's ray to [param point] starts.
func _ray_start(camera: Camera3D, point: Vector3) -> Vector3:
	if camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		return camera.global_position
	# Every ray of an orthogonal camera runs along its axis.
	var axis: Vector3 = camera.global_basis.z
	return point + axis * (camera.global_position - point).dot(axis)
