extends GdUnitTestSuite
## Biome: it hands a BiomeConfig to its parts, hands it again when one of its parts is
## swapped, and stops listening to a biome it no longer shows. ARC-04, SCN-05, ART-01, DBG-01.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/biome/biome.tscn")

var _biome: Biome
var _config: BiomeConfig
var _sun: Node3D
var _light: DirectionalLight3D


func before_test() -> void:
	_config = BiomeConfig.new()
	_config.sky = SkyConfig.new()
	_config.ambient = AmbientConfig.new()
	_config.depth = DepthConfig.new()
	_config.sun = SunConfig.new()
	_config.palette = PaletteConfig.new()
	_config.fog = FogConfig.new()
	_biome = auto_free(BIOME_SCENE.instantiate())
	add_child(_biome)
	_sun = _biome.get_node(^"Sun")
	_light = _biome.get_node(^"Sun/Light")
	_biome.apply(_config)


func test_the_scene_shows_the_games_biome_on_its_own() -> void:
	var biome: Biome = auto_free(BIOME_SCENE.instantiate())

	add_child(biome)

	var world_environment: WorldEnvironment = biome.get_node(^"Sky/WorldEnvironment")
	assert_object(biome.config).is_not_null()
	assert_object(world_environment.environment).is_same(BiomeSky.ENVIRONMENT)


func test_apply_shows_the_biome_it_is_given() -> void:
	var other: BiomeConfig = BiomeConfig.new()
	other.sun = SunConfig.new()
	other.sun.shadow_blur = 2.5

	_biome.apply(other)

	assert_object(_biome.config).is_same(other)
	assert_float(_light.shadow_blur).is_equal_approx(2.5, 0.0001)


func test_swapping_a_part_of_the_biome_shows_the_new_part() -> void:
	var softer: SunConfig = SunConfig.new()
	softer.shadow_blur = 3.0

	_config.set_value(&"sun", softer)

	assert_float(_light.shadow_blur).is_equal_approx(3.0, 0.0001)


func test_taking_a_part_out_of_the_biome_hides_it() -> void:
	_config.set_value(&"sun", null)

	assert_bool(_sun.visible).is_false()


func test_applying_no_biome_hides_every_part() -> void:
	_biome.apply(null)

	for part: Node in _biome.get_children():
		assert_bool((part as Node3D).visible).is_false()


func test_a_biome_that_was_replaced_is_no_longer_listened_to() -> void:
	_biome.apply(BiomeConfig.new())

	assert_array(_config.changed.get_connections()).is_empty()
	assert_array(_config.sun.changed.get_connections()).is_empty()


func test_a_round_sky_is_passed_on_to_the_sky_part() -> void:
	var sky: BiomeSky = _biome.get_node(^"Sky")

	_biome.sky_roundness = 1.0

	assert_float(sky.roundness).is_equal(1.0)
	_biome.sky_roundness = 0.0
