class_name WaterSplash
extends Node3D
## What the water throws up where something falls in: a short column that rises and sinks
## back, and a few drops. The rings round it are the surface's.

## How high the column of a splash of strength 1 rises.
@export_range(0.0, 0.5, 0.001, "suffix:m") var column_height: float = 0.14
## How long the column takes to rise, and then to sink back.
@export_range(0.05, 2.0, 0.01, "suffix:s") var column_time: float = 0.25

## How far the column and the drops lean when the splash leans all the way.
@export_range(0.0, 80.0, 0.1, "radians_as_degrees") var max_lean: float = deg_to_rad(40.0)

var _tween: Tween
## How fast the drops of a splash of strength 1 fly off, slowest and fastest.
var _drop_speeds: Vector2

@onready var _column: MeshInstance3D = %Column
@onready var _drops: CPUParticles3D = %Drops


func _ready() -> void:
	_column.visible = false
	_drop_speeds = Vector2(_drops.initial_velocity_min, _drops.initial_velocity_max)


## Splashes at [param place] of what holds the splash, on the water. A splash of
## [param strength] 2 throws its column twice as high and its drops twice as fast. It
## leans the way [param heading] points over the water (x, z), all the way at length 1.
func play_at(place: Vector3, strength: float = 1.0, heading: Vector2 = Vector2.ZERO) -> void:
	position = place
	basis = Basis.IDENTITY
	if not heading.is_zero_approx():
		var forward := Vector3(heading.x, 0.0, heading.y)
		basis = Basis(Vector3.UP.cross(forward).normalized(), heading.length() * max_lean)
	var rise: float = column_height * strength
	_drops.initial_velocity_min = _drop_speeds.x * strength
	_drops.initial_velocity_max = _drop_speeds.y * strength
	_drops.restart()
	if _tween != null:
		_tween.kill()
	_column.visible = true
	_set_column(0.0)
	_tween = create_tween()
	_tween.tween_method(_set_column, 0.0, rise, column_time).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_column, rise, 0.0, column_time).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_column.hide)


## Whether the column or the drops still show.
func is_showing() -> bool:
	return _column.visible or _drops.emitting


## Stands the column [param tall] on the water: its mesh is one metre tall.
func _set_column(tall: float) -> void:
	_column.scale.y = maxf(tall, 0.0001)
	_column.position.y = tall * 0.5
