class_name Water
extends Node3D
## The water of one height of a hole: every water tile of one layer, as one surface. The
## surface is solid and lit as the floors of the hole are. A sensor under it says when the
## ball falls in: the water splashes there, and the ball is seen sinking.
##
## What the water reflects and what sank in it are drawn by its mirror: a second camera,
## which copies the one of the game, looks at a world of its own that holds the hole
## upside down under the water and the thing that sank. The surface paints the mirror's
## picture, bent by its waves. The mirror is drawn at a share of the screen's size.
##
## The course builder gives it what it shows before it enters the tree: the mesh of its
## cells, the boxes of its sensor and the meshes it reflects. A picture of the hole may
## take its sensor away before that: it then shows and reports nothing.

## The ball fell into the water.
signal ball_fell_in(ball: Ball)

const _REFLECTION_MATERIAL: ShaderMaterial = preload(
	"res://scenes/core/water/water_reflection.tres"
)

const _WATER_HEIGHT: StringName = &"water_height"
const _MIRROR: StringName = &"mirror"
const _CLEAR_DEPTH: StringName = &"clear_depth"
const _SIZE: StringName = &"size"
const _TILE_SIZE: StringName = &"tile_size"
const _SPLASH: StringName = &"splash"
const _SPLASH_HEADING: StringName = &"splash_heading"
const _RING_DELAY: StringName = &"ring_delay"
const _RING_LIFE: StringName = &"ring_life"
const _MOVED: StringName = &"moved"
## The rings of a splash, as many as the surface's shader draws.
const _RINGS: int = 3
## Far enough for a reflection never to be left out as off screen: turned over, its mesh
## is not where its own box says.
const _REFLECTION_CULL_MARGIN: float = 16384.0
## The splash the surface shows when there is none.
const _NO_SPLASH: Vector4 = Vector4(0.0, 0.0, -1.0, 1.0)

## How fast something must go as it enters the water for a splash of strength 1. A splash
## is as strong as the thing is fast, between the two strengths below.
@export_range(0.1, 10.0, 0.01, "suffix:m/s") var full_splash_speed: float = 1.5
## The weakest splash: what slips into the water still stirs it.
@export_range(0.0, 1.0, 0.01) var min_splash_strength: float = 0.35
## The strongest splash, however fast the thing.
@export_range(1.0, 5.0, 0.01) var max_splash_strength: float = 2.2

## How fast something must move over the water as it falls in for its splash to lean all
## the way: slower, the splash leans in proportion.
@export_range(0.1, 10.0, 0.01, "suffix:m/s") var full_lean_speed: float = 1.5

## How fast the water slows what dives into it on its way down: the higher, the shorter
## the dive.
@export_range(0.0, 60.0, 0.1) var sink_drag: float = 30.0
## How fast the water slows it on its way over the hole: the lower, the further it slides
## on the way it was rolling.
@export_range(0.0, 60.0, 0.1) var sink_slide_drag: float = 6.0
## How fast a thing goes on sinking once the water has slowed it.
@export_range(0.0, 1.0, 0.005, "suffix:m/s") var sink_speed: float = 0.25

## The size of the mirror's picture, as a share of the screen's.
@export_range(0.1, 1.0, 0.05) var mirror_scale: float = 0.5

## The water's cells as one flat mesh, with what the surface's shader reads from each.
var mesh: ArrayMesh
## The side of a tile of the hole.
var tile_size: float = 0.25
## The boxes the sensor is made of, in the hole: under the surface, over every cell.
var sensor_boxes: Array[AABB] = []
## The meshes of the hole the water reflects.
var reflected: Array[Mesh] = []

## How long the rings of a splash show, in seconds: what the surface's material says.
var _rings_time: float = 0.0
var _splash_age: float = 0.0
var _splash_place: Vector2
var _splash_strength: float = 1.0
var _is_splashing: bool = false
## The height of the water, in the hole: kept, for the mesh does not change.
var _height: float = 0.0
## What sank: where it is and how it moves, in the water's own space, its radius and how
## far under the surface it is lost from sight.
var _sunk_place: Vector3
var _sunk_velocity: Vector3
var _sunk_radius: float = 0.0
var _clear_depth: float = 0.0
## The things that move over the hole and the reflection of each.
var _moving: Dictionary[MeshInstance3D, MeshInstance3D] = {}

@onready var _surface: MeshInstance3D = %Surface
@onready var _mirror: SubViewport = %Mirror
@onready var _mirror_camera: Camera3D = %MirrorCamera
@onready var _reflections: Node3D = %Reflections
@onready var _sunk: MeshInstance3D = %Sunk
@onready var _sensor: Area3D = get_node_or_null(^"%Sensor")


func _ready() -> void:
	_surface.mesh = mesh
	_surface.set_instance_shader_parameter(_TILE_SIZE, tile_size)
	_surface.set_instance_shader_parameter(_SPLASH, _NO_SPLASH)
	# The surface's material is this water's own: it shows the picture of its mirror.
	var surface: ShaderMaterial = _surface.material_override.duplicate()
	surface.set_shader_parameter(_MIRROR, _mirror.get_texture())
	_surface.material_override = surface
	_height = height()
	var sunk: ShaderMaterial = _sunk.material_override
	_sunk.set_instance_shader_parameter(_WATER_HEIGHT, _height)
	_clear_depth = sunk.get_shader_parameter(_CLEAR_DEPTH)
	get_viewport().size_changed.connect(_size_the_mirror)
	_size_the_mirror()
	set_notify_transform(true)
	_place_the_mirror()
	aim_mirror()
	var ring_delay: float = surface.get_shader_parameter(_RING_DELAY)
	var ring_life: float = surface.get_shader_parameter(_RING_LIFE)
	_rings_time = ring_life + ring_delay * (_RINGS - 1)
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


func _process(delta: float) -> void:
	aim_mirror()
	_follow_what_moves()
	if _is_splashing:
		_age_the_splash(delta)
	if _sunk.visible:
		_sink(delta)


## The height of the water, in the hole.
func height() -> float:
	return mesh.get_aabb().position.y if mesh != null else 0.0


## How strong the splash of something that enters the water at [param speed] is: 1 at
## [member full_splash_speed], and in proportion to the speed around it.
func splash_strength(speed: float) -> float:
	return clampf(absf(speed) / full_splash_speed, min_splash_strength, max_splash_strength)


## How far the splash of something that moves at [param velocity] of the world leans, and
## which way over the water (x, z): no length for a thing that falls straight down, 1 at
## [member full_lean_speed] and faster.
func splash_heading(velocity: Vector3) -> Vector2:
	var local: Vector3 = global_basis.inverse() * velocity
	return (Vector2(local.x, local.z) / full_lean_speed).limit_length(1.0)


## Splashes at [param place] of the world, as strongly as [param strength] says and
## leaning as [param heading] says (see [method splash_heading]): rings and a swell on the
## surface. Nothing is seen sinking there: see [method sink_at].
func splash_at(place: Vector3, strength: float = 1.0, heading: Vector2 = Vector2.ZERO) -> void:
	_sunk.visible = false
	_splash(place, strength, heading)


## Shows a round thing of [param radius] that went under at [param place] of the world,
## moving at [param velocity] of the world: it splashes as hard as it was fast, leaning
## the way it moved, and is seen under the water diving on that way, slowed by the water,
## then sinking out of sight.
func sink_at(place: Vector3, radius: float, velocity: Vector3) -> void:
	_sunk_place = to_local(place)
	_sunk_velocity = global_basis.inverse() * velocity
	_sunk_radius = radius
	_sunk.set_instance_shader_parameter(_SIZE, radius)
	_sunk.set_instance_shader_parameter(_MOVED, _sunk_place)
	_sunk.visible = true
	_splash(place, splash_strength(velocity.length()), splash_heading(velocity))


func _splash(place: Vector3, strength: float, heading: Vector2) -> void:
	var local: Vector3 = to_local(place)
	_splash_place = Vector2(local.x, local.z)
	_splash_strength = strength
	_splash_age = 0.0
	_is_splashing = true
	_surface.set_instance_shader_parameter(_SPLASH_HEADING, heading)
	_surface.set_instance_shader_parameter(
		_SPLASH, Vector4(_splash_place.x, _splash_place.y, 0.0, strength)
	)


## Reflects [param shown], a thing that moves over the hole, as the hole is reflected: its
## mesh drawn again, wherever it goes, until it leaves the tree. The reflection does not
## turn with it: for round things, such as the ball.
func reflect(shown: MeshInstance3D) -> void:
	if _moving.has(shown):
		return
	_moving[shown] = _reflection_of(shown.mesh)
	shown.tree_exiting.connect(_forget.bind(shown), CONNECT_ONE_SHOT)
	_follow_what_moves()


## Makes the mirror see as the camera that shows this water does now. The water does it
## every frame: this is for a picture drawn before the next one.
func aim_mirror() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	_mirror_camera.global_transform = camera.get_global_transform_interpolated()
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


## Moves what sank on its way: the water slows it down to its sinking, and it is gone when
## it is too deep to be seen.
func _sink(delta: float) -> void:
	var slide: float = exp(-sink_slide_drag * delta)
	_sunk_velocity.x *= slide
	_sunk_velocity.z *= slide
	_sunk_velocity.y = -sink_speed + (_sunk_velocity.y + sink_speed) * exp(-sink_drag * delta)
	_sunk_place += _sunk_velocity * delta
	_sunk.set_instance_shader_parameter(_MOVED, _sunk_place)
	if _height - _sunk_place.y - _sunk_radius > _clear_depth:
		_sunk.visible = false


## Puts each reflection of a thing that moves where the thing is seen.
func _follow_what_moves() -> void:
	for shown: MeshInstance3D in _moving:
		var reflection: MeshInstance3D = _moving[shown]
		reflection.visible = shown.is_visible_in_tree()
		var seen: Vector3 = shown.get_global_transform_interpolated().origin
		reflection.set_instance_shader_parameter(_MOVED, to_local(seen))


func _age_the_splash(delta: float) -> void:
	_splash_age += delta
	if _splash_age > _rings_time:
		_is_splashing = false
		_surface.set_instance_shader_parameter(_SPLASH, _NO_SPLASH)
		return
	_surface.set_instance_shader_parameter(
		_SPLASH, Vector4(_splash_place.x, _splash_place.y, _splash_age, _splash_strength)
	)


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
	sink_at(ball.global_position, ball.config.radius, ball.linear_velocity)
	ball_fell_in.emit(ball)
