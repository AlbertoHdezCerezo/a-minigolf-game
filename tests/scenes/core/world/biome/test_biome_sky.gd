extends GdUnitTestSuite
## BiomeSky: it gives the world its sky environment, copies the sky's colours and the
## settings of its shape to the sky shader, and takes the environment away when the biome
## has no sky. It also gives the same settings to the world shaders, for the fog.
## SCN-05, SCN-06, ART-01, ARC-16, DBG-01.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/world/biome/biome.tscn")
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")

var _sky: BiomeSky
var _world_environment: WorldEnvironment
var _material: ShaderMaterial
var _biome: BiomeConfig


func before_test() -> void:
	var scene: Node = auto_free(BIOME_SCENE.instantiate())
	add_child(scene)
	_sky = scene.get_node(^"Sky")
	_world_environment = scene.get_node(^"Sky/WorldEnvironment")
	_material = BiomeSky.ENVIRONMENT.sky.sky_material as ShaderMaterial
	_biome = BiomeConfig.new()
	_biome.sky = SkyConfig.new()
	_biome.sky_shape = ArcsSkyShapeConfig.new()


func test_apply_gives_the_world_the_sky_environment() -> void:
	_sky.apply(_biome)

	assert_object(_world_environment.environment).is_same(BiomeSky.ENVIRONMENT)


func test_apply_copies_the_colours_and_the_shape_to_the_shader() -> void:
	_biome.sky.top_color = Color.RED
	_biome.sky.center_color = Color.GREEN
	_biome.sky.bottom_color = Color.BLUE
	_biome.sky.disc_color = Color.WHITE
	_set_the_shape()

	_sky.apply(_biome)

	for setting: StringName in BiomeSky.COLOR_PARAMETERS:
		assert_that(_material.get_shader_parameter(setting)).is_equal(_biome.sky.get(setting))
	assert_int(_material.get_shader_parameter(&"kind")).is_equal(SkyShapeConfig.Kind.ARCS)
	assert_float(_material.get_shader_parameter(&"curve")).is_equal(-1.5)
	for setting: StringName in _shared_settings():
		(
			assert_that(_material.get_shader_parameter(setting))
			. override_failure_message("%s was not copied" % setting)
			. is_equal(_biome.sky_shape.get(setting))
		)


func test_every_setting_of_the_sky_and_of_each_kind_of_shape_reaches_the_shaders() -> void:
	var uniforms: Array[String] = []
	for uniform: Dictionary in _material.shader.get_shader_uniform_list():
		uniforms.append(uniform["name"])

	for uniform: StringName in BiomeSky.UNIFORMS:
		(
			assert_bool(uniforms.has(String(uniform)))
			. override_failure_message("sky.gdshader has no uniform %s" % uniform)
			. is_true()
		)
		var is_given: bool = (
			BiomeSky.COLOR_PARAMETERS.has(uniform) or BiomeSky.SHAPE_PARAMETERS.has(uniform)
		)
		assert_bool(is_given).is_true()
	for setting: Dictionary in ConfigValues.settings_of(_biome.sky):
		assert_bool(BiomeSky.COLOR_PARAMETERS.has(StringName(str(setting["name"])))).is_true()
	for setting: StringName in _shared_settings():
		(
			assert_bool(BiomeSky.SHAPE_PARAMETERS.has(setting))
			. override_failure_message("%s is not given to the shaders" % setting)
			. is_true()
		)


func test_a_shape_of_another_kind_gives_its_kind_and_its_curve() -> void:
	var rays := RaysSkyShapeConfig.new()
	rays.spread = 0.8
	_biome.sky_shape = rays

	_sky.apply(_biome)

	assert_int(Parameters.read(Parameters.SKY_KIND)).is_equal(SkyShapeConfig.Kind.RAYS)
	assert_float(Parameters.read(Parameters.SKY_CURVE)).is_equal_approx(0.8, 0.0001)


func test_a_biome_without_a_shape_has_the_plain_sky() -> void:
	_biome.sky_shape = null

	_sky.apply(_biome)

	assert_int(Parameters.read(Parameters.SKY_KIND)).is_equal(SkyShapeConfig.Kind.BANDS)
	assert_float(Parameters.read(Parameters.SKY_CENTER_HEIGHT)).is_equal(0.5)
	assert_float(Parameters.read(Parameters.SKY_DISC_RADIUS)).is_equal(0.0)


func test_a_live_edit_of_the_shape_shows_at_once() -> void:
	_sky.apply(_biome)

	_biome.sky_shape.set_value(&"repeats", 4.0)

	assert_float(_material.get_shader_parameter(&"repeats")).is_equal(4.0)


func test_a_shape_that_was_replaced_is_no_longer_listened_to() -> void:
	var old: SkyShapeConfig = _biome.sky_shape
	_sky.apply(_biome)
	_biome.sky_shape = BandsSkyShapeConfig.new()
	_sky.apply(_biome)

	old.set_value(&"repeats", 7.0)

	assert_float(_material.get_shader_parameter(&"repeats")).is_equal(1.0)


func test_a_live_edit_shows_at_once() -> void:
	_sky.apply(_biome)

	_biome.sky.set_value(&"top_color", Color.WHITE)

	assert_that(_material.get_shader_parameter(&"top_color")).is_equal(Color.WHITE)


func test_a_biome_without_a_sky_takes_the_environment_away() -> void:
	_sky.apply(_biome)

	_sky.apply(BiomeConfig.new())

	assert_object(_world_environment.environment).is_null()


func test_a_sky_that_comes_back_gives_the_environment_again() -> void:
	_sky.apply(BiomeConfig.new())

	_sky.apply(_biome)

	assert_object(_world_environment.environment).is_same(BiomeSky.ENVIRONMENT)


func test_apply_gives_the_world_shaders_the_skys_colours_as_plain_numbers() -> void:
	_biome.sky.top_color = Color(0.1, 0.2, 0.3)
	_biome.sky.center_color = Color(0.4, 0.5, 0.6)
	_biome.sky.bottom_color = Color(0.7, 0.8, 0.9)
	_biome.sky.disc_color = Color(0.3, 0.2, 0.1)

	_sky.apply(_biome)

	var top: Vector3 = Parameters.read(Parameters.SKY_TOP_COLOR)
	var center: Vector3 = Parameters.read(Parameters.SKY_CENTER_COLOR)
	var bottom: Vector3 = Parameters.read(Parameters.SKY_BOTTOM_COLOR)
	var disc: Vector3 = Parameters.read(Parameters.SKY_DISC_COLOR)
	assert_bool(top.is_equal_approx(Vector3(0.1, 0.2, 0.3))).is_true()
	assert_bool(center.is_equal_approx(Vector3(0.4, 0.5, 0.6))).is_true()
	assert_bool(bottom.is_equal_approx(Vector3(0.7, 0.8, 0.9))).is_true()
	assert_bool(disc.is_equal_approx(Vector3(0.3, 0.2, 0.1))).is_true()


func test_apply_gives_the_world_shaders_the_skys_shape_and_its_disc() -> void:
	_set_the_shape()

	_sky.apply(_biome)

	assert_int(Parameters.read(Parameters.SKY_KIND)).is_equal(SkyShapeConfig.Kind.ARCS)
	assert_float(Parameters.read(Parameters.SKY_CURVE)).is_equal(-1.5)
	for setting: StringName in _shared_settings():
		(
			assert_that(Parameters.read(BiomeSky.SHAPE_PARAMETERS[setting]))
			. override_failure_message("%s was not given to the world shaders" % setting)
			. is_equal(_biome.sky_shape.get(setting))
		)


func test_the_skys_colours_are_declared_as_plain_numbers() -> void:
	# Declared as colours they would reach the world shaders changed, and the fog would no
	# longer end in the sky's colour.
	var colors: Array[StringName] = [
		Parameters.SKY_TOP_COLOR,
		Parameters.SKY_CENTER_COLOR,
		Parameters.SKY_BOTTOM_COLOR,
		Parameters.SKY_DISC_COLOR,
	]
	for parameter: StringName in colors:
		var declared: Variant = ProjectSettings.get_setting("shader_globals/" + parameter)

		assert_str(declared["type"]).is_equal("vec3")


func _set_the_shape() -> void:
	var arcs := _biome.sky_shape as ArcsSkyShapeConfig
	arcs.curve = -1.5
	arcs.center_height = 0.25
	arcs.tilt_degrees = 40.0
	arcs.repeats = 4.0
	arcs.steps = 6.0
	arcs.top_reach = 0.25
	arcs.bottom_reach = 0.0
	arcs.disc_x = 0.7
	arcs.disc_y = 0.3
	arcs.disc_radius = 0.2
	arcs.disc_softness = 1.0


## The settings every kind of shape has.
func _shared_settings() -> Array[StringName]:
	var names: Array[StringName] = []
	for setting: Dictionary in ConfigValues.settings_of(BandsSkyShapeConfig.new()):
		names.append(StringName(str(setting["name"])))
	return names
