@tool
class_name BiomeSky
extends BiomePart
## The background of a biome, drawn by sky.gdshader. It also gives the sky's settings to the
## world shaders, which fade the blocks under the hole into it. Every BiomeSky shares one
## environment, so one Biome shows at a time. SCN-05, SCN-06, ART-01, ARC-16.

const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")

## The sky's environment: the background from sky.gdshader. Its own file, so
## leaving the sky out can never drop it from a scene saved in the editor.
const ENVIRONMENT: Environment = preload("res://scenes/core/biome/sky_environment.tres")
## The sky shader's background uniforms, each set from the SkyConfig setting of the same name.
const UNIFORMS: Array[StringName] = [
	&"top_color",
	&"center_color",
	&"bottom_color",
	&"center_height",
]

## How the sky is painted: 0 in bands by height, as the game shows it, and 1 as a glow
## round the middle of the screen, as the level editor shows it. It is a way of looking at
## a biome, not one of its settings.
var roundness: float = 0.0:
	set(value):
		roundness = clampf(value, 0.0, 1.0)
		if _settings != null and is_node_ready():
			Parameters.write(Parameters.SKY_ROUNDNESS, roundness)

@onready var _world_environment: WorldEnvironment = $WorldEnvironment
@onready var _material: ShaderMaterial = ENVIRONMENT.sky.sky_material as ShaderMaterial


func _leave_out() -> void:
	_world_environment.environment = null


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.sky


func _refresh() -> void:
	var sky := _settings as SkyConfig
	_world_environment.environment = ENVIRONMENT
	for parameter: StringName in UNIFORMS:
		var value: Variant = sky.get(parameter)
		# Writing a uniform redraws the sky, so only what differs is written (ARC-01).
		if _material.get_shader_parameter(parameter) != value:
			_material.set_shader_parameter(parameter, value)
	# The same settings for the world shaders, which fade the blocks into the sky (SCN-06).
	Parameters.write(Parameters.SKY_TOP_COLOR, _as_numbers(sky.top_color))
	Parameters.write(Parameters.SKY_CENTER_COLOR, _as_numbers(sky.center_color))
	Parameters.write(Parameters.SKY_BOTTOM_COLOR, _as_numbers(sky.bottom_color))
	Parameters.write(Parameters.SKY_CENTER_HEIGHT, sky.center_height)
	Parameters.write(Parameters.SKY_ROUNDNESS, roundness)


## A colour as three plain numbers, so the world shaders blend the sky's colours exactly as
## the sky shader does.
func _as_numbers(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)
