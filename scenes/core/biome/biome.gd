@tool
class_name Biome
extends Node3D
## The place around the course, taken from a BiomeConfig: sky, ambient light, depth, palette
## and fog.
## Each child BiomePart applies one feature; add a part to add a feature. ARC-04, SCN-05,
## SCN-06, ART-01.

## The biome shown. Its parts are applied again when one of them is swapped.
@export var config: BiomeConfig:
	set = apply

var _parts: Array[BiomePart] = []

@onready var _fog: BiomeFog = $Fog


func _ready() -> void:
	for child: Node in get_children():
		if child is BiomePart:
			_parts.append(child as BiomePart)
	# Inspector edits send no changed, so the editor applies the biome on every frame instead.
	set_process(Engine.is_editor_hint())
	_apply_to_parts()


func _process(_delta: float) -> void:
	_apply_to_parts()


## Shows [param biome]; null leaves every part out.
func apply(biome: BiomeConfig) -> void:
	if config:
		config.changed.disconnect(_apply_to_parts)
	config = biome
	if config:
		config.changed.connect(_apply_to_parts)
	_apply_to_parts()


## Moves the fog for as long as the hole lies behind the menu: see [method BiomeFog.shift].
func shift_fog(heights: Vector2, share: float, raised: float) -> void:
	_fog.shift(heights, share, raised)


func _apply_to_parts() -> void:
	for part: BiomePart in _parts:
		part.apply(config)
