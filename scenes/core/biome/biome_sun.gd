@tool
class_name BiomeSun
extends BiomePart
## The sun of a biome. It only casts shadows, and only the floors show them: the shadow's
## tone and strength are shared with every world shader (see BiomeShaderParameters and
## painted_light.gdshaderinc). It is fixed in the world, so the shadows stay where they are
## when the view turns. SCN-05, ART-01, ARC-16.

const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")

@onready var _light: DirectionalLight3D = $Light


## Hiding the light stops the shadows; the shaders are also told there are none.
func _leave_out() -> void:
	Parameters.write(Parameters.SUN_SHADOW_STRENGTH, 0.0)


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.sun


func _refresh() -> void:
	var sun := _settings as SunConfig
	_light.shadow_blur = sun.shadow_blur
	rotation_degrees = Vector3(-sun.elevation_degrees, sun.direction_degrees, 0.0)
	Parameters.write(Parameters.SUN_SHADOW_TINT, sun.shadow_tint)
	Parameters.write(Parameters.SUN_SHADOW_STRENGTH, sun.shadow_strength)
