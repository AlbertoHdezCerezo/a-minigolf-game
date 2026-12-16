@tool
class_name Biome
extends Node3D
## The place around the course, taken from a BiomeConfig: sky, ambient light, depth, sun and
## palette.
## Each child BiomePart applies one feature; add a part to add a feature. The fog (SCN-06) is
## not built yet. ARC-04, SCN-05, ART-01.

## The biome shown. Its parts are applied again when one of them is swapped.
@export var config: BiomeConfig:
	set = apply

var _parts: Array[BiomePart] = []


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


func _apply_to_parts() -> void:
	for part: BiomePart in _parts:
		part.apply(config)
