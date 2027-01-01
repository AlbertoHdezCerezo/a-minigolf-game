class_name Water
extends Node3D
## The water of one height of a hole: every water tile of one layer, as one surface. The
## surface is solid, and the shadows of the sun fall on it. A sensor under it says when the
## ball falls in, and the water's feedback answers: a splash, the ball seen sinking, a
## sound.
##
## What the water reflects and what sank in it are drawn by its mirror: a second camera,
## which copies the one of the game, looks at a world of its own that holds the hole
## upside down under the water and the thing that sank. The surface paints the mirror's
## picture, bent by its waves. The mirror is drawn at a share of the screen's size.
##
## The hole builder gives it what it shows before it enters the tree: the mesh of its
## cells, the boxes of its sensor and the meshes it reflects. A picture of the hole may
## take its sensor away before that: it then shows and reports nothing.

## The ball fell into the water.
signal ball_fell_in(ball: Ball)

const _REFLECTION_MATERIAL: ShaderMaterial = preload(
	"res://scenes/core/world/water/water_reflection.tres"
)

const _WATER_HEIGHT: StringName = &"water_height"
const _MIRROR: StringName = &"mirror"
const _TILE_SIZE: StringName = &"tile_size"
const _LAYER: StringName = &"layer"
const _FOCUSED_LAYER: StringName = &"focused_layer"
const _MOVED: StringName = &"moved"
## Far enough for a reflection never to be left out as off screen: turned over, its mesh
## is not where its own box says.
const _REFLECTION_CULL_MARGIN: float = 16384.0

## The size of the mirror's picture, as a share of the screen's.
@export_range(0.1, 1.0, 0.05) var mirror_scale: float = 0.5

## The water's cells as one flat mesh, with what the surface's shader reads from each.
var mesh: ArrayMesh
## The side of a tile of the hole.
var tile_size: float = 0.25
## The layer of the hole it is on.
var layer: int = 0
## The boxes the sensor is made of, in the hole: under the surface, over every cell.
var sensor_boxes: Array[AABB] = []
## The meshes of the hole the water reflects.
var reflected: Array[Mesh] = []

## The height of the water, in the hole: kept, for the mesh does not change.
var _height: float = 0.0
## The things that move over the hole and the reflection of each.
var _moving: Dictionary[MeshInstance3D, MeshInstance3D] = {}

@onready var _surface: MeshInstance3D = %Surface
@onready var _mirror: SubViewport = %Mirror
@onready var _mirror_camera: Camera3D = %MirrorCamera
@onready var _reflections: Node3D = %Reflections
@onready var _sunk: MeshInstance3D = %Sunk
@onready var _sensor: Area3D = get_node_or_null(^"%Sensor")
@onready var _feedback: WaterFeedback = %Feedback


func _ready() -> void:
	_surface.mesh = mesh
	_surface.set_instance_shader_parameter(_TILE_SIZE, tile_size)
	_surface.set_instance_shader_parameter(_LAYER, float(layer))
	# The surface's material is this water's own: it shows the picture of its mirror.
	var surface: ShaderMaterial = _surface.material_override.duplicate()
	surface.set_shader_parameter(_MIRROR, _mirror.get_texture())
	_surface.material_override = surface
	_height = height()
	_sunk.set_instance_shader_parameter(_WATER_HEIGHT, _height)
	_feedback.water_height = _height
	get_viewport().size_changed.connect(_size_the_mirror)
	_size_the_mirror()
	set_notify_transform(true)
	_place_the_mirror()
	_aim_mirror()
	_render_reflections()
	if _sensor == null:
		return
	for box: AABB in sensor_boxes:
		var shape := BoxShape3D.new()
		shape.size = box.size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = box.get_center()
		_sensor.add_child(collision)
	_sensor.body_entered.connect(_on_sensor_body_entered)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_place_the_mirror()


## Its scene gives it a late priority: the camera has moved by then.
func _process(_delta: float) -> void:
	_aim_mirror()
	_follow_what_moves()


## The height of the water, in the hole.
func height() -> float:
	return mesh.get_aabb().position.y if mesh != null else 0.0


## Greys it out unless it is on [param focused], the layer in focus. Below 0 there is none.
## For a water in the tree. EDIT-05.
func focus_layer(focused: int) -> void:
	_surface.set_instance_shader_parameter(_FOCUSED_LAYER, float(focused))


## Reflects [param shown], a thing that moves over the hole, as the hole is reflected: its
## mesh drawn again, wherever it goes, until it leaves the tree. The reflection does not
## turn with it: for round things, such as the ball.
func reflect(shown: MeshInstance3D) -> void:
	if _moving.has(shown):
		return
	_moving[shown] = _reflection_of(shown.mesh)
	shown.tree_exiting.connect(_forget.bind(shown), CONNECT_ONE_SHOT)
	_follow_what_moves()


## Draws the mirror once more, as the camera that shows this water sees now, and then not
## until it is asked again: for a picture of one frame, where nothing moves.
func draw_once() -> void:
	set_process(false)
	_aim_mirror()
	_mirror.render_target_update_mode = SubViewport.UPDATE_ONCE


## Makes the mirror see as the camera that shows this water does now.
func _aim_mirror() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	_mirror_camera.global_transform = _drawn_transform_of(camera)
	_mirror_camera.projection = camera.projection
	_mirror_camera.keep_aspect = camera.keep_aspect
	_mirror_camera.fov = camera.fov
	_mirror_camera.size = camera.size
	_mirror_camera.near = camera.near
	_mirror_camera.far = camera.far
	# The game's camera is moved off its middle to keep the hole clear of a notch.
	_mirror_camera.h_offset = camera.h_offset
	_mirror_camera.v_offset = camera.v_offset
	_mirror_camera.frustum_offset = camera.frustum_offset


## Where [param node] is drawn in this frame. The engine works it out for what glides between two
## ticks. For the rest it keeps where it was in the last frame, which in a picture drawn at once
## (HolePicture) is where the hole before had it.
func _drawn_transform_of(node: Node3D) -> Transform3D:
	if node.is_physics_interpolated():
		return node.get_global_transform_interpolated()
	return node.global_transform


## Stops reflecting [param shown].
func _forget(shown: MeshInstance3D) -> void:
	var reflection: MeshInstance3D = _moving[shown]
	_moving.erase(shown)
	reflection.queue_free()


## Makes the mirror's picture a share of the screen's size.
func _size_the_mirror() -> void:
	# In the screen's own pixels: the visible rect is in the units the window is stretched from.
	var screen: Vector2 = get_viewport().get_texture().get_size()
	_mirror.size = Vector2i((screen * mirror_scale).ceil()).maxi(2)


## Puts what the mirror shows where this water is: its world is not the hole's.
func _place_the_mirror() -> void:
	_reflections.global_transform = global_transform
	_sunk.global_transform = global_transform


## Puts each reflection of a thing that moves where the thing is seen.
func _follow_what_moves() -> void:
	for shown: MeshInstance3D in _moving:
		var reflection: MeshInstance3D = _moving[shown]
		reflection.visible = shown.is_visible_in_tree()
		var seen: Vector3 = _drawn_transform_of(shown).origin
		reflection.set_instance_shader_parameter(_MOVED, to_local(seen))


## The hole drawn again for the reflection: each of its meshes with the reflection's
## material, which turns it over.
func _render_reflections() -> void:
	for reflected_mesh: Mesh in reflected:
		_reflection_of(reflected_mesh)


## A mesh drawn again as a reflection on this water.
func _reflection_of(reflected_mesh: Mesh) -> MeshInstance3D:
	var reflection := MeshInstance3D.new()
	reflection.mesh = reflected_mesh
	reflection.material_override = _REFLECTION_MATERIAL
	reflection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reflection.extra_cull_margin = _REFLECTION_CULL_MARGIN
	_reflections.add_child(reflection)
	reflection.set_instance_shader_parameter(_WATER_HEIGHT, _height)
	return reflection


func _on_sensor_body_entered(body: Node3D) -> void:
	var ball: Ball = body as Ball
	if ball == null:
		return
	_feedback.fall_in(ball, ball.linear_velocity)
	ball_fell_in.emit(ball)
