@tool
class_name BiomeSun
extends BiomePart
## The sun of a biome: colour, strength, direction and shadows. It is fixed in the world, so
## the light and the shadows stay where they are when the view turns. SCN-05, ART-01.

@onready var _light: DirectionalLight3D = $Light


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.sun


func _refresh() -> void:
	var sun := _settings as SunConfig
	_light.light_color = sun.color
	_light.light_energy = sun.energy
	_light.shadow_opacity = sun.shadow_opacity
	_light.shadow_blur = sun.shadow_blur
	rotation_degrees = Vector3(-sun.elevation_degrees, sun.direction_degrees, 0.0)
