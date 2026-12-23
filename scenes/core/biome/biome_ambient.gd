@tool
class_name BiomeAmbient
extends BiomePart
## The painted light of a biome: where it comes from, shared with every world shader (see
## BiomeShaderParameters and painted_light.gdshaderinc). A biome without it keeps the light
## where it last was. SCN-05, ART-01, ARC-16.

const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")


## The direction the light comes from, flat on the ground (x, z): 0° is +Z, 90° is +X.
static func light_direction(degrees: float) -> Vector2:
	var angle: float = deg_to_rad(degrees)
	return Vector2(sin(angle), cos(angle))


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.ambient


func _refresh() -> void:
	var ambient := _settings as AmbientConfig
	Parameters.write(
		Parameters.AMBIENT_LIGHT_DIRECTION, light_direction(ambient.light_direction_degrees)
	)
