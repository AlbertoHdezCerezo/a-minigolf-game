extends GdUnitTestSuite
## BiomeSky: it gives the world its sky environment, copies every sky setting to the sky
## shader, and takes the environment away when the biome has no sky. It also gives the same
## settings to the world shaders, for the fog. SCN-05, SCN-06, ART-01, ARC-16, DBG-01.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/biome/biome.tscn")
const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")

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


func test_apply_gives_the_world_the_sky_environment() -> void:
	_sky.apply(_biome)

	assert_object(_world_environment.environment).is_same(BiomeSky.ENVIRONMENT)


func test_apply_copies_every_sky_setting_to_the_shader() -> void:
	_biome.sky.top_color = Color.RED
	_biome.sky.center_color = Color.GREEN
	_biome.sky.bottom_color = Color.BLUE
	_biome.sky.center_height = 0.25

	_sky.apply(_biome)

	for parameter: StringName in BiomeSky.UNIFORMS:
		(
			assert_that(_material.get_shader_parameter(parameter))
			. override_failure_message("%s was not copied" % parameter)
			. is_equal(_biome.sky.get(parameter))
		)


func test_every_sky_setting_has_a_uniform_in_the_shader() -> void:
	var uniforms: Array[String] = []
	for uniform: Dictionary in _material.shader.get_shader_uniform_list():
		uniforms.append(uniform["name"])

	for property: Dictionary in _biome.sky.get_editable_properties():
		if property["usage"] & PROPERTY_USAGE_GROUP:
			continue
		var setting: String = property["name"]
		(
			assert_bool(uniforms.has(setting))
			. override_failure_message("sky.gdshader has no uniform for %s" % setting)
			. is_true()
		)
		assert_bool(BiomeSky.UNIFORMS.has(StringName(setting))).is_true()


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
	_biome.sky.center_height = 0.25

	_sky.apply(_biome)

	var top: Vector3 = Parameters.read(Parameters.SKY_TOP_COLOR)
	var center: Vector3 = Parameters.read(Parameters.SKY_CENTER_COLOR)
	var bottom: Vector3 = Parameters.read(Parameters.SKY_BOTTOM_COLOR)
	assert_bool(top.is_equal_approx(Vector3(0.1, 0.2, 0.3))).is_true()
	assert_bool(center.is_equal_approx(Vector3(0.4, 0.5, 0.6))).is_true()
	assert_bool(bottom.is_equal_approx(Vector3(0.7, 0.8, 0.9))).is_true()
	assert_float(Parameters.read(Parameters.SKY_CENTER_HEIGHT)).is_equal(0.25)


func test_the_skys_colours_are_declared_as_plain_numbers() -> void:
	# Declared as colours they would reach the world shaders changed, and the fog would no
	# longer end in the sky's colour.
	var colors: Array[StringName] = [
		Parameters.SKY_TOP_COLOR, Parameters.SKY_CENTER_COLOR, Parameters.SKY_BOTTOM_COLOR
	]
	for parameter: StringName in colors:
		var declared: Variant = ProjectSettings.get_setting("shader_globals/" + parameter)

		assert_str(declared["type"]).is_equal("vec3")


func test_the_sky_is_painted_in_bands_unless_it_is_made_round() -> void:
	_sky.apply(_biome)

	assert_float(Parameters.read(Parameters.SKY_ROUNDNESS)).is_equal(0.0)


func test_a_round_sky_is_given_to_every_shader() -> void:
	_sky.apply(_biome)

	_sky.roundness = 1.0

	assert_float(Parameters.read(Parameters.SKY_ROUNDNESS)).is_equal(1.0)
	_sky.roundness = 0.0


func test_a_sky_stays_round_when_its_settings_change() -> void:
	_sky.roundness = 1.0
	_sky.apply(_biome)

	_biome.sky.center_height = 0.3

	assert_float(Parameters.read(Parameters.SKY_ROUNDNESS)).is_equal(1.0)
	_sky.roundness = 0.0
