@tool
class_name BiomePalette
extends BiomePart
## The surface colours of a biome, shared with every world shader (see
## BiomeShaderParameters). ART-01, ARC-16.

const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.palette


func _refresh() -> void:
	var palette := _settings as PaletteConfig
	Parameters.write(Parameters.GROUND_TOP_COLOR, palette.ground_top_color)
	Parameters.write(Parameters.GROUND_LIT_COLOR, palette.ground_lit_color)
	Parameters.write(Parameters.GROUND_SHADE_COLOR, palette.ground_shade_color)
	Parameters.write(Parameters.FLOOR_TOP_COLOR, palette.floor_top_color)
	Parameters.write(Parameters.FLOOR_LIT_COLOR, palette.floor_lit_color)
	Parameters.write(Parameters.FLOOR_SHADE_COLOR, palette.floor_shade_color)
	Parameters.write(Parameters.WALL_TOP_COLOR, palette.wall_top_color)
	Parameters.write(Parameters.WALL_LIT_COLOR, palette.wall_lit_color)
	Parameters.write(Parameters.WALL_SHADE_COLOR, palette.wall_shade_color)
	Parameters.write(Parameters.TEE_COLOR, palette.tee_color)
	Parameters.write(Parameters.CUP_COLOR, palette.cup_color)
	Parameters.write(Parameters.FLAG_COLOR, palette.flag_color)
	Parameters.write(Parameters.TRAIL_COLOR, palette.trail_color)
	Parameters.write(Parameters.WATER_COLOR, palette.water_color)
	Parameters.write(Parameters.WATER_DEEP_COLOR, palette.water_deep_color)
	Parameters.write(Parameters.WATER_FOAM_COLOR, palette.water_foam_color)
	Parameters.write(Parameters.WATER_REFLECTION_COLOR, palette.water_reflection_color)
