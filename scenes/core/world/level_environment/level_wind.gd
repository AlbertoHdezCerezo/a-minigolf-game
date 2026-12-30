@tool
class_name LevelWind
extends LevelEnvironmentPart
## The wind of a level, shared with the flag's shader (see BiomeShaderParameters). Without a
## wind the air is still. ARC-05, ARC-10, ARC-16.

const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")


func _pick(environment: LevelEnvironmentConfig) -> EditableConfig:
	return environment.wind


func _refresh() -> void:
	var wind := _settings as WindConfig
	# The shaders take where the wind blows to, the config where it blows from.
	Parameters.write(Parameters.WIND_DIRECTION, -flat_direction(wind.direction_degrees))
	Parameters.write(Parameters.WIND_STRENGTH, wind.strength)


func _leave_out() -> void:
	Parameters.write(Parameters.WIND_STRENGTH, 0.0)
