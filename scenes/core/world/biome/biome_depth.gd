@tool
class_name BiomeDepth
extends BiomePart
## The depth of a biome: the blend of the blocks' sides into a deep colour as they go down,
## shared with every world shader (see BiomeShaderParameters and painted_light.gdshaderinc).
## A biome without it has flat sides. SCN-05, ART-01, ARC-16.

const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")


func _leave_out() -> void:
	Parameters.write(Parameters.DEPTH_STRENGTH, 0.0)


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.depth


func _refresh() -> void:
	var depth := _settings as DepthConfig
	Parameters.write(Parameters.DEPTH_STRENGTH, depth.strength)
	Parameters.write(Parameters.DEPTH_COLOR, depth.color)
	Parameters.write(Parameters.DEPTH_TOP_HEIGHT, depth.top_height)
	Parameters.write(Parameters.DEPTH_DISTANCE, depth.distance)
