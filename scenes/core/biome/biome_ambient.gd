@tool
class_name BiomeAmbient
extends BiomePart
## The ambient light of a biome: the painted tones of the faces, shared with every world
## shader (see BiomeShaderParameters and painted_light.gdshaderinc). A biome without it shows
## every surface in its plain colour. SCN-05, ART-01, ARC-16.

const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")


## The direction the light comes from, flat on the ground (x, z): 0° is +Z, 90° is +X.
static func light_direction(degrees: float) -> Vector2:
	var angle: float = deg_to_rad(degrees)
	return Vector2(sin(angle), cos(angle))


## White tones: every surface in its plain colour.
func _leave_out() -> void:
	Parameters.write(Parameters.AMBIENT_TOP_TINT, Color.WHITE)
	Parameters.write(Parameters.AMBIENT_LIGHT_SIDE_TINT, Color.WHITE)
	Parameters.write(Parameters.AMBIENT_SHADE_SIDE_TINT, Color.WHITE)


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.ambient


func _refresh() -> void:
	var ambient := _settings as AmbientConfig
	Parameters.write(Parameters.AMBIENT_TOP_TINT, ambient.top_tint)
	Parameters.write(Parameters.AMBIENT_LIGHT_SIDE_TINT, ambient.light_side_tint)
	Parameters.write(Parameters.AMBIENT_SHADE_SIDE_TINT, ambient.shade_side_tint)
	Parameters.write(
		Parameters.AMBIENT_LIGHT_DIRECTION, light_direction(ambient.light_direction_degrees)
	)
