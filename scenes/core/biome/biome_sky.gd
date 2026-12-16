@tool
class_name BiomeSky
extends BiomePart
## The background of a biome, drawn by sky.gdshader. Every BiomeSky shares one environment,
## so one Biome shows at a time. SCN-05, ART-01.

## The sky's environment: the background from sky.gdshader. Its own file, so
## leaving the sky out can never drop it from a scene saved in the editor.
const ENVIRONMENT: Environment = preload("res://scenes/core/biome/sky_environment.tres")
## The sky shader's background uniforms, each set from the SkyConfig setting of the same name.
const PARAMETERS: Array[StringName] = [
	&"top_color",
	&"center_color",
	&"bottom_color",
	&"center_height",
]

@onready var _world_environment: WorldEnvironment = $WorldEnvironment
@onready var _material: ShaderMaterial = ENVIRONMENT.sky.sky_material as ShaderMaterial


func _leave_out() -> void:
	_world_environment.environment = null


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.sky


func _refresh() -> void:
	_world_environment.environment = ENVIRONMENT
	for parameter: StringName in PARAMETERS:
		var value: Variant = _settings.get(parameter)
		# Writing a uniform redraws the sky, so only what differs is written (ARC-01).
		if _material.get_shader_parameter(parameter) != value:
			_material.set_shader_parameter(parameter, value)
