@tool
class_name BiomeAmbient
extends BiomePart
## The ambient light of a biome: a soft fill from above and below. It travels through the
## sky's environment, because Godot only lights by direction from a sky: a biome without a
## sky has no ambient light either. The environment is shared, so it keeps what the last
## BiomeAmbient set. SCN-05, ART-01.

const ENVIRONMENT: Environment = BiomeSky.ENVIRONMENT
const ABOVE_COLOR: StringName = &"ambient_above_color"
const BELOW_COLOR: StringName = &"ambient_below_color"

@onready var _material: ShaderMaterial = ENVIRONMENT.sky.sky_material as ShaderMaterial


func _leave_out() -> void:
	_light_from(Environment.AMBIENT_SOURCE_DISABLED)


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.ambient


func _refresh() -> void:
	var ambient := _settings as AmbientConfig
	_light_from(Environment.AMBIENT_SOURCE_SKY)
	_set_color(ABOVE_COLOR, ambient.above_color)
	_set_color(BELOW_COLOR, ambient.below_color)


func _light_from(source: Environment.AmbientSource) -> void:
	# GDScript does not let a property of a constant be set directly.
	var environment: Environment = ENVIRONMENT
	environment.ambient_light_source = source


## Writing a colour rebuilds the ambient light, so only a colour that differs is written
## (ARC-01).
func _set_color(parameter: StringName, color: Color) -> void:
	if _material.get_shader_parameter(parameter) != color:
		_material.set_shader_parameter(parameter, color)
