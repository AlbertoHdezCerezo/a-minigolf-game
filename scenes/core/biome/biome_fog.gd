@tool
class_name BiomeFog
extends BiomePart
## The fog of a biome: the heights between which the blocks under the hole fade into the sky,
## shared with every world shader (see BiomeShaderParameters and painted_light.gdshaderinc).
## A biome without it has no fog, and neither has a biome without a sky: there would be
## nothing to fade into. SCN-06, ARC-16.

const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")


func _leave_out() -> void:
	Parameters.write(Parameters.FOG_STRENGTH, 0.0)


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.fog if biome.sky else null


func _refresh() -> void:
	var fog := _settings as FogConfig
	Parameters.write(Parameters.FOG_STRENGTH, fog.strength)
	Parameters.write(Parameters.FOG_TOP, fog.top)
	Parameters.write(Parameters.FOG_BOTTOM, fog.bottom)
