@tool
class_name Biome
extends Node3D
## The place around the course, taken from a BiomeConfig: sky, ambient light, depth, sun,
## palette and fog.
## Each child BiomePart applies one feature; add a part to add a feature. ARC-04, SCN-05,
## SCN-06, ART-01.

## The biome shown. Its parts are applied again when one of them is swapped.
@export var config: BiomeConfig:
	set = apply

## How the sky is painted: 0 in bands by height, 1 as a glow round the middle of the screen.
## See [member BiomeSky.roundness].
var sky_roundness: float = 0.0:
	set(value):
		sky_roundness = value
		_round_the_sky()

var _parts: Array[BiomePart] = []


func _ready() -> void:
	for child: Node in get_children():
		if child is BiomePart:
			_parts.append(child as BiomePart)
	# Inspector edits send no changed, so the editor applies the biome on every frame instead.
	set_process(Engine.is_editor_hint())
	_round_the_sky()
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


func _round_the_sky() -> void:
	for part: BiomePart in _parts:
		if part is BiomeSky:
			(part as BiomeSky).roundness = sky_roundness


func _apply_to_parts() -> void:
	for part: BiomePart in _parts:
		part.apply(config)
