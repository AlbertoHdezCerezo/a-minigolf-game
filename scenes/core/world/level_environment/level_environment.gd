@tool
class_name LevelEnvironment
extends Node3D
## The environment of a level, taken from a LevelEnvironmentConfig: its sun and its wind.
## Each child LevelEnvironmentPart applies one feature; add a part to add a feature. What
## its parts give the shaders is global, so the one applied last shows: only a LevelPicture has a
## second one in the tree, and the game's is applied again after it. SCN-05, ART-01, ARC-10.

## The environment shown. Its parts are applied again when one of them is swapped.
@export var config: LevelEnvironmentConfig:
	set = apply

## The shadows its sun casts: whoever shows a hole gives it the hole and the ball.
var sun_shadow: SunShadow:
	get:
		return _sun.shadow

var _parts: Array[LevelEnvironmentPart] = []

@onready var _sun: LevelSun = $Sun


func _ready() -> void:
	for child: Node in get_children():
		if child is LevelEnvironmentPart:
			_parts.append(child as LevelEnvironmentPart)
	# Inspector edits send no changed, so the editor applies the environment on every frame.
	set_process(Engine.is_editor_hint())
	_apply_to_parts()


func _process(_delta: float) -> void:
	_apply_to_parts()


## Shows [param environment]; null leaves every part out.
func apply(environment: LevelEnvironmentConfig) -> void:
	if config:
		config.changed.disconnect(_apply_to_parts)
	config = environment
	if config:
		config.changed.connect(_apply_to_parts)
	_apply_to_parts()


func _apply_to_parts() -> void:
	for part: LevelEnvironmentPart in _parts:
		part.apply(config)
