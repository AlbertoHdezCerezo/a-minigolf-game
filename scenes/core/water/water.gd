class_name Water
extends Node3D
## The water of one height of a hole: every water tile of one layer, as one surface. It
## draws the bed, the reflection of the hole lying on it and the surface over both, and a
## sensor under the surface says when the ball falls in: the water splashes there.
##
## The course builder gives it what it shows before it enters the tree: the mesh of its
## cells, the boxes of its sensor, the meshes it reflects and the cells it covers.

## The ball fell into the water.
signal ball_fell_in(ball: Ball)

const REFLECTION_MATERIAL: ShaderMaterial = preload("res://scenes/core/water/water_reflection.tres")

const _WATER_HEIGHT: StringName = &"water_height"
const _CELLS: StringName = &"cells"
const _CELLS_REGION: StringName = &"cells_region"
const _TILE_SIZE: StringName = &"tile_size"
const _SPLASH: StringName = &"splash"
const _SPLASH_HEADING: StringName = &"splash_heading"
const _RING_DELAY: StringName = &"ring_delay"
const _RING_LIFE: StringName = &"ring_life"
const _MOVED: StringName = &"moved"
const _SUNK_COLOR: StringName = &"sunk_color"
const _SUNK_RADIUS: StringName = &"sunk_radius"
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

## The water's cells as one flat mesh, with what the surface's shader reads from each.
var mesh: ArrayMesh
## The side of a tile of the hole.
var tile_size: float = 0.25
## The boxes the sensor is made of, in the hole: under the surface, over every cell.
var sensor_boxes: Array[AABB] = []
## The meshes of the hole the water reflects.
var reflected: Array[Mesh] = []
## The cells that hold water, one texel each: white where there is water.
var cells: Texture2D
## Where [member cells] lies on the ground of the hole: its corner (x, z) and its size.
var cells_region: Rect2

## How long the rings of a splash show, in seconds: what the surface's material says.
var _rings_time: float = 0.0
var _splash_age: float = 0.0
var _splash_place: Vector2
var _splash_strength: float = 1.0
var _is_splashing: bool = false
## The reflections' material with this water's height and cells.
var _reflection_material: ShaderMaterial
## The things that move over the hole and the reflection of each.
var _moving: Dictionary[MeshInstance3D, MeshInstance3D] = {}

@onready var _bed: MeshInstance3D = %Bed
@onready var _surface: MeshInstance3D = %Surface
@onready var _reflections: Node3D = %Reflections
@onready var _sensor: Area3D = %Sensor


func _ready() -> void:
	set_process(false)
	_bed.mesh = mesh
	_surface.mesh = mesh
	_surface.set_instance_shader_parameter(_TILE_SIZE, tile_size)
	_surface.set_instance_shader_parameter(_SPLASH, _NO_SPLASH)
	var surface: ShaderMaterial = _surface.material_override
	var ring_delay: float = surface.get_shader_parameter(_RING_DELAY)
	var ring_life: float = surface.get_shader_parameter(_RING_LIFE)
	_rings_time = ring_life + ring_delay * (_RINGS - 1)
	_render_reflections()
	for box: AABB in sensor_boxes:
		var shape := BoxShape3D.new()
		shape.size = box.size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = box.get_center()
		_sensor.add_child(collision)
	_sensor.body_entered.connect(_on_sensor_body_entered)


func _process(delta: float) -> void:
	_follow_what_moves()
	if _is_splashing:
		_age_the_splash(delta)
	set_process(_is_splashing or not _moving.is_empty())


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
	_surface.set_instance_shader_parameter(_SUNK_RADIUS, 0.0)
	_splash(place, strength, heading)


## Splashes at [param place] of the world as [method splash_at] does, and shows a round
## thing of [param radius] and [param color] sinking there, out of sight.
func sink_at(
	place: Vector3,
	radius: float,
	color: Color,
	strength: float = 1.0,
	heading: Vector2 = Vector2.ZERO
) -> void:
	_surface.set_instance_shader_parameter(_SUNK_RADIUS, radius)
	_surface.set_instance_shader_parameter(_SUNK_COLOR, color)
	_splash(place, strength, heading)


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
	set_process(true)


## Reflects [param shown], a thing that moves over the hole, as the hole is reflected: its
## mesh drawn again, wherever it goes. The reflection does not turn with it: for round
## things, such as the ball.
func reflect(shown: MeshInstance3D) -> void:
	var reflection: MeshInstance3D = _reflection_of(shown.mesh)
	# It is drawn from where the thing is seen, between two steps of the physics too.
	reflection.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_moving[shown] = reflection
	_follow_what_moves()
	set_process(true)


## Puts each reflection of a thing that moves where the thing is seen, and lets go of the
## things that are gone.
func _follow_what_moves() -> void:
	for shown: MeshInstance3D in _moving.keys():
		var reflection: MeshInstance3D = _moving[shown]
		if not is_instance_valid(shown):
			_moving.erase(shown)
			reflection.queue_free()
			continue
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
## material, which turns it over. The material is this water's own, for its height and its
## cells are: baked with the hole, as its meshes are.
func _render_reflections() -> void:
	_reflection_material = REFLECTION_MATERIAL.duplicate()
	_reflection_material.set_shader_parameter(_WATER_HEIGHT, height())
	_reflection_material.set_shader_parameter(_CELLS, cells)
	_reflection_material.set_shader_parameter(
		_CELLS_REGION,
		Vector4(
			cells_region.position.x,
			cells_region.position.y,
			cells_region.size.x,
			cells_region.size.y
		)
	)
	for reflected_mesh: Mesh in reflected:
		_reflection_of(reflected_mesh)


## A mesh drawn again as a reflection on this water.
func _reflection_of(reflected_mesh: Mesh) -> MeshInstance3D:
	var reflection := MeshInstance3D.new()
	reflection.mesh = reflected_mesh
	reflection.material_override = _reflection_material
	reflection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reflection.extra_cull_margin = _REFLECTION_CULL_MARGIN
	_reflections.add_child(reflection)
	return reflection


func _on_sensor_body_entered(body: Node3D) -> void:
	var ball: Ball = body as Ball
	if ball == null:
		return
	# How fast it goes says how strong the splash is; how it moves over the water, how the
	# splash leans.
	var velocity: Vector3 = ball.linear_velocity
	sink_at(
		ball.global_position,
		ball.config.radius,
		ball.config.color,
		splash_strength(velocity.length()),
		splash_heading(velocity)
	)
	ball_fell_in.emit(ball)
