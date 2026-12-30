@tool
class_name LevelSun
extends LevelEnvironmentPart
## The sun of a level. It gives every world shader where it stands, which picks the lit walls,
## and how strong its shadows are (see BiomeShaderParameters and painted_light.gdshaderinc).
## The shadow caster under it throws the shadows the same way, and adds no light. Fixed in the
## world: it does not turn with the view. Without a sun there are no cast shadows. SCN-05,
## ART-01, ARC-10, ARC-16.

const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")

@onready var _shadow_caster: DirectionalLight3D = $ShadowCaster


## Where a sun at [param direction_degrees] and [param elevation_degrees] stands, as a vector
## of length 1 pointing at it.
static func towards_sun(direction_degrees: float, elevation_degrees: float) -> Vector3:
	var elevation: float = deg_to_rad(elevation_degrees)
	return flat_direction(direction_degrees) * cos(elevation) + Vector3.UP * sin(elevation)


func _pick(environment: LevelEnvironmentConfig) -> EditableConfig:
	return environment.sun


func _refresh() -> void:
	var sun := _settings as SunConfig
	# A light shines along its -Z axis: turned like this, it shines from where the sun stands.
	rotation_degrees = Vector3(-sun.elevation_degrees, sun.direction_degrees, 0.0)
	_shadow_caster.shadow_blur = sun.shadow_blur
	Parameters.write(
		Parameters.SUN_DIRECTION, towards_sun(sun.direction_degrees, sun.elevation_degrees)
	)
	Parameters.write(Parameters.SUN_SHADOW_STRENGTH, sun.shadow_strength)


## The shaders are told there are no shadows to show: a floor would wait for a light that
## never comes, and show as all shadow.
func _leave_out() -> void:
	Parameters.write(Parameters.SUN_SHADOW_STRENGTH, 0.0)
