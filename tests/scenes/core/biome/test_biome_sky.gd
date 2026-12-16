extends GdUnitTestSuite
## BiomeSky: it gives the world its sky environment, copies every sky setting to the sky
## shader, and takes the environment away when the biome has no sky. SCN-05, ART-01, DBG-01.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/biome/biome.tscn")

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

	for parameter: StringName in BiomeSky.PARAMETERS:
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
		assert_bool(BiomeSky.PARAMETERS.has(StringName(setting))).is_true()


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
