class_name PaperStage
extends SubViewport
## The world everything made of paper stands in, apart from the hole's: its own 3D world and a
## camera. One unit is one design pixel, the middle of the screen is the origin, x goes right,
## y up, and z towards the player. What lies at z = 0 is as large as it was designed.
## Pieces cover each other in the order of the tree, as in 2D: what comes later is on top.
## A PaperPicture shows it. FRONT-06, ARC-31, PLAT-07.

## How far back the camera stands unless a stage says otherwise.
const USUAL_DISTANCE: float = 2200.0
## The smallest picture a viewport can have.
const SMALLEST: Vector2i = Vector2i(2, 2)
## The near and far ends of what the camera sees.
const _NEAR: float = 100.0
const _FAR: float = 4000.0

## How far back the camera stands: the closer, the stronger the perspective.
@export_range(500.0, 3500.0, 10.0) var camera_distance: float = USUAL_DISTANCE
## Where the camera stands, right of the middle and up. It looks straight ahead from there, so
## thick things show their foot and their right side, while what lies at z = 0 stays in place.
@export var eye: Vector2 = Vector2(520.0, -1050.0)

## Whether it is out of sight: it then draws nothing, and gives back the memory of its picture, as
## large as the screen, and of everything printed on its paper.
var is_away: bool = false:
	set(value):
		is_away = value
		render_target_update_mode = UPDATE_DISABLED if is_away else UPDATE_ALWAYS
		if is_node_ready():
			_fit_the_window()
		for printed: Node in find_children("*", "PaperPrint", true, false):
			(printed as PaperPrint).is_away = is_away

var _is_order_stale: bool = false

@onready var _camera: Camera3D = %Camera3D


## Returns how many of the screen's own pixels a design pixel of [param window] takes.
static func pixels_per_unit(window: Window) -> float:
	return maxf(window.size.y / window.get_visible_rect().size.y, 0.01)


## Returns the point of [param node]'s own plane, in its own pixels, that shows at
## [param screen_position], given as input events give it. A plane seen from its edge gives
## a point infinitely far away.
static func point_on(node: Node3D, screen_position: Vector2) -> Vector2:
	var camera: Camera3D = node.get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.INF
	var off_middle: Vector2 = screen_position - node.get_tree().root.get_visible_rect().size / 2.0
	# Worked out here because the camera's own rays leave out how far to the side it stands.
	var to_node: Transform3D = node.global_transform.affine_inverse()
	var from: Vector3 = to_node * camera.global_position
	var along: Vector3 = to_node * Vector3(off_middle.x, -off_middle.y, 0.0) - from
	if is_zero_approx(along.z):
		return Vector2.INF
	var point: Vector3 = from - along * (from.z / along.z)
	return Vector2(point.x, point.y)


## Returns where on the screen [param place], in [param node]'s own space, shows: the way back of
## [method point_on].
static func shown_at(node: Node3D, place: Vector3) -> Vector2:
	var camera: Camera3D = node.get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.INF
	var from: Vector3 = camera.global_position
	var along: Vector3 = node.global_transform * place - from
	if is_zero_approx(along.z):
		return Vector2.INF
	var shown: Vector3 = from - along * (from.z / along.z)
	var middle: Vector2 = node.get_tree().root.get_visible_rect().size / 2.0
	return middle + Vector2(shown.x, -shown.y)


func _ready() -> void:
	own_world_3d = true
	# Paper moves every frame, not every physics tick.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	transparent_bg = true
	child_order_changed.connect(_on_child_order_changed)
	get_tree().root.size_changed.connect(_fit_the_window)
	_fit_the_window()
	order_pieces()


## Numbers the pieces in the order of the tree. Called when the stage is ready and when one of
## its own children comes or goes; whoever adds a piece deeper down calls it.
func order_pieces() -> void:
	_is_order_stale = false
	var order: int = Material.RENDER_PRIORITY_MIN
	for piece: Node in find_children("*", "MeshInstance3D", true, false):
		var material: Material = (piece as MeshInstance3D).material_override
		if material == null:
			continue
		if order > Material.RENDER_PRIORITY_MAX:
			push_error("PaperStage: more pieces than can be put in order.")
			return
		material.render_priority = order
		order += 1


func _fit_the_window() -> void:
	var window: Window = get_tree().root
	var shown: Vector2 = window.get_visible_rect().size
	size = SMALLEST if is_away else Vector2i((shown * pixels_per_unit(window)).round()).maxi(1)
	_camera.position = Vector3(eye.x, eye.y, camera_distance)
	# Sizes at the near end, seen from the camera, for what lies at z = 0.
	var closer: float = _NEAR / camera_distance
	_camera.set_frustum(shown.y * closer, -eye * closer, _NEAR, _FAR)


func _on_child_order_changed() -> void:
	if _is_order_stale or not is_inside_tree():
		return
	_is_order_stale = true
	# A child that has just come is not ready yet, and has no material to number.
	order_pieces.call_deferred()
