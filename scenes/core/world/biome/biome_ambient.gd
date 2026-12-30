@tool
class_name BiomeAmbient
extends BiomePart
## The ambient light of a biome: the painted tone of the shadows, shared with every world
## shader (see BiomeShaderParameters and painted_light.gdshaderinc). A biome without it shows
## a floor in its plain colour, in a shadow too. SCN-05, ART-01, ARC-16.

const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")


## A white tone: a floor in its plain colour, in a shadow too.
func _leave_out() -> void:
	Parameters.write(Parameters.AMBIENT_SHADOW_TINT, Color.WHITE)


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.ambient


func _refresh() -> void:
	var ambient := _settings as AmbientConfig
	Parameters.write(Parameters.AMBIENT_SHADOW_TINT, ambient.shadow_tint)
