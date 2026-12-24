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
const _RING_DELAY: StringName = &"ring_delay"
const _RING_LIFE: StringName = &"ring_life"
## The rings of a splash, as many as the surface's shader draws.
const _RINGS: int = 3
## Far enough for a reflection never to be left out as off screen: turned over, its mesh
## is not where its own box says.
const _REFLECTION_CULL_MARGIN: float = 16384.0
## The splash the surface shows when there is none.
const _NO_SPLASH: Vector3 = Vector3(0.0, 0.0, -1.0)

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

@onready var _bed: MeshInstance3D = %Bed
@onready var _surface: MeshInstance3D = %Surface
@onready var _reflections: Node3D = %Reflections
@onready var _sensor: Area3D = %Sensor
@onready var _splash: WaterSplash = %Splash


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
	_splash_age += delta
	if _splash_age > _rings_time:
		_surface.set_instance_shader_parameter(_SPLASH, _NO_SPLASH)
		set_process(false)
		return
	_surface.set_instance_shader_parameter(
		_SPLASH, Vector3(_splash_place.x, _splash_place.y, _splash_age)
	)


## The height of the water, in the hole.
func height() -> float:
	return mesh.get_aabb().position.y if mesh != null else 0.0


## Splashes at [param place] of the world: rings on the surface, a column and a few drops.
func splash_at(place: Vector3) -> void:
	var local: Vector3 = to_local(place)
	_splash_place = Vector2(local.x, local.z)
	_splash_age = 0.0
	set_process(true)
	_splash.play_at(Vector3(local.x, height(), local.z))


## The hole drawn again for the reflection: each of its meshes with the reflection's
## material, which turns it over. The material is this water's own, for its height and its
## cells are: baked with the hole, as its meshes are.
func _render_reflections() -> void:
	var material: ShaderMaterial = REFLECTION_MATERIAL.duplicate()
	material.set_shader_parameter(_WATER_HEIGHT, height())
	material.set_shader_parameter(_CELLS, cells)
	material.set_shader_parameter(
		_CELLS_REGION,
		Vector4(
			cells_region.position.x,
			cells_region.position.y,
			cells_region.size.x,
			cells_region.size.y
		)
	)
	for reflected_mesh: Mesh in reflected:
		var reflection := MeshInstance3D.new()
		reflection.mesh = reflected_mesh
		reflection.material_override = material
		reflection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		reflection.extra_cull_margin = _REFLECTION_CULL_MARGIN
		_reflections.add_child(reflection)


func _on_sensor_body_entered(body: Node3D) -> void:
	var ball: Ball = body as Ball
	if ball == null:
		return
	splash_at(ball.global_position)
	ball_fell_in.emit(ball)
