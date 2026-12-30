@tool
class_name BiomeSky
extends BiomePart
## The background of a biome, drawn by sky.gdshader in the biome's colours and in the
## shape the biome gives it. It also gives the sky's settings to the world shaders, which
## fade the blocks under the hole into it. Every BiomeSky shares one environment, so one
## Biome shows at a time. SCN-05, SCN-06, ART-01, ARC-16.

const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")

## The sky's environment: the background from sky.gdshader. Its own file, so
## leaving the sky out can never drop it from a scene saved in the editor.
const ENVIRONMENT: Environment = preload("res://scenes/core/world/biome/sky_environment.tres")
## The sky shader's uniforms. Each has the name of a setting of the SkyConfig or of the
## SkyShapeConfig, but for the kind and the curve, which the shape answers for.
const UNIFORMS: Array[StringName] = [
	&"top_color",
	&"center_color",
	&"bottom_color",
	&"center_height",
	&"kind",
	&"tilt_degrees",
	&"curve",
	&"repeats",
	&"steps",
	&"top_reach",
	&"bottom_reach",
	&"disc_color",
	&"disc_x",
	&"disc_y",
	&"disc_radius",
	&"disc_softness",
]
## The sky's colours, each with the parameter that gives it to the world shaders.
const COLOR_PARAMETERS: Dictionary[StringName, StringName] = {
	&"top_color": Parameters.SKY_TOP_COLOR,
	&"center_color": Parameters.SKY_CENTER_COLOR,
	&"bottom_color": Parameters.SKY_BOTTOM_COLOR,
	&"disc_color": Parameters.SKY_DISC_COLOR,
}
## The kind and the numbers of the sky's shape, each with the parameter that gives it to the
## world shaders.
const SHAPE_PARAMETERS: Dictionary[StringName, StringName] = {
	&"center_height": Parameters.SKY_CENTER_HEIGHT,
	&"kind": Parameters.SKY_KIND,
	&"tilt_degrees": Parameters.SKY_TILT_DEGREES,
	&"curve": Parameters.SKY_CURVE,
	&"repeats": Parameters.SKY_REPEATS,
	&"steps": Parameters.SKY_STEPS,
	&"top_reach": Parameters.SKY_TOP_REACH,
	&"bottom_reach": Parameters.SKY_BOTTOM_REACH,
	&"disc_x": Parameters.SKY_DISC_X,
	&"disc_y": Parameters.SKY_DISC_Y,
	&"disc_radius": Parameters.SKY_DISC_RADIUS,
	&"disc_softness": Parameters.SKY_DISC_SOFTNESS,
}

## The shape of the sky shown: the biome's, or the plain one when it has none.
var _shape: SkyShapeConfig
var _plain_shape: SkyShapeConfig = BandsSkyShapeConfig.new()

@onready var _world_environment: WorldEnvironment = $WorldEnvironment
@onready var _material: ShaderMaterial = ENVIRONMENT.sky.sky_material as ShaderMaterial


## Shows the sky of [param biome] in the shape the biome gives it, and again when either
## changes.
func apply(biome: BiomeConfig) -> void:
	if _shape:
		_shape.changed.disconnect(_refresh)
	_shape = null
	if biome and biome.sky:
		_shape = biome.sky_shape if biome.sky_shape else _plain_shape
		_shape.changed.connect(_refresh)
	super(biome)


func _leave_out() -> void:
	_world_environment.environment = null


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.sky


func _refresh() -> void:
	var sky := _settings as SkyConfig
	_world_environment.environment = ENVIRONMENT
	for parameter: StringName in UNIFORMS:
		var value: Variant = _value_of(sky, parameter)
		# Writing a uniform redraws the sky, so only what differs is written (ARC-01).
		if _material.get_shader_parameter(parameter) != value:
			_material.set_shader_parameter(parameter, value)
	# The same settings for the world shaders, which fade the blocks into the sky (SCN-06).
	for setting: StringName in COLOR_PARAMETERS:
		var color: Color = sky.get(setting)
		Parameters.write(COLOR_PARAMETERS[setting], _as_numbers(color))
	for setting: StringName in SHAPE_PARAMETERS:
		Parameters.write(SHAPE_PARAMETERS[setting], _value_of(sky, setting))


## What the shaders take for [param uniform]: a colour of [param sky], or a setting of the
## shape.
func _value_of(sky: SkyConfig, uniform: StringName) -> Variant:
	if COLOR_PARAMETERS.has(uniform):
		return sky.get(uniform)
	if uniform == &"kind":
		return _shape.get_kind()
	if uniform == &"curve":
		return _shape.get_curve()
	return _shape.get(uniform)


## A colour as three plain numbers, so the world shaders blend the sky's colours exactly as
## the sky shader does.
func _as_numbers(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)
