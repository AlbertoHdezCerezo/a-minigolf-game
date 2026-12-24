class_name WaterSplash
extends Node3D
## What the water throws up where something falls in: a short column that rises and sinks
## back, and a few drops. The rings round it are the surface's.

## How high the column rises.
@export_range(0.0, 0.5, 0.001, "suffix:m") var column_height: float = 0.14
## How long the column takes to rise, and then to sink back.
@export_range(0.05, 2.0, 0.01, "suffix:s") var column_time: float = 0.25

var _tween: Tween

@onready var _column: MeshInstance3D = %Column
@onready var _drops: CPUParticles3D = %Drops


func _ready() -> void:
	_column.visible = false


## Splashes at [param place] of what holds the splash, on the water.
func play_at(place: Vector3) -> void:
	position = place
	_drops.restart()
	if _tween != null:
		_tween.kill()
	_column.visible = true
	_set_column(0.0)
	_tween = create_tween()
	_tween.tween_method(_set_column, 0.0, column_height, column_time).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_column, column_height, 0.0, column_time).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_column.hide)


## Whether the column or the drops still show.
func is_showing() -> bool:
	return _column.visible or _drops.emitting


## Stands the column [param tall] on the water: its mesh is one metre tall.
func _set_column(tall: float) -> void:
	_column.scale.y = maxf(tall, 0.0001)
	_column.position.y = tall * 0.5
