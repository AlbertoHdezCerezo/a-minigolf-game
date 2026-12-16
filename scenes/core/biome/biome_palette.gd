@tool
class_name BiomePalette
extends BiomePart
## The surface colours of a biome, shared with every world shader as global shader parameters.
## ART-01, ARC-16.

## The global shader parameters this part writes, each from the PaletteConfig setting of the
## same name.
const PARAMETERS: Array[StringName] = [
	&"floor_color",
	&"wall_color",
	&"tee_color",
	&"cup_color",
	&"flag_color",
	&"trail_color",
]


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.palette


func _refresh() -> void:
	for parameter: StringName in PARAMETERS:
		RenderingServer.global_shader_parameter_set(parameter, _settings.get(parameter))
