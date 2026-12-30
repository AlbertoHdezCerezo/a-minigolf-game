extends GdUnitTestSuite
## Biome: it hands a BiomeConfig to its parts, hands it again when one of its parts is
## swapped, and stops listening to a biome it no longer shows. ARC-04, SCN-05, ART-01, DBG-01.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/world/biome/biome.tscn")
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const TOLERANCE: float = 0.0001

var _biome: Biome
var _config: BiomeConfig
var _depth: Node3D


func before_test() -> void:
	_config = BiomeConfig.new()
	_config.sky = SkyConfig.new()
	_config.ambient = AmbientConfig.new()
	_config.depth = DepthConfig.new()
	_config.palette = PaletteConfig.new()
	_config.fog = FogConfig.new()
	_biome = auto_free(BIOME_SCENE.instantiate())
	add_child(_biome)
	_depth = _biome.get_node(^"Depth")
	_biome.apply(_config)


func test_the_scene_shows_the_games_biome_on_its_own() -> void:
	var biome: Biome = auto_free(BIOME_SCENE.instantiate())

	add_child(biome)

	var world_environment: WorldEnvironment = biome.get_node(^"Sky/WorldEnvironment")
	assert_object(biome.config).is_not_null()
	assert_object(world_environment.environment).is_same(BiomeSky.ENVIRONMENT)


func test_apply_shows_the_biome_it_is_given() -> void:
	var other: BiomeConfig = BiomeConfig.new()
	other.depth = DepthConfig.new()
	other.depth.strength = 0.25

	_biome.apply(other)

	assert_object(_biome.config).is_same(other)
	assert_float(Parameters.read(Parameters.DEPTH_STRENGTH)).is_equal_approx(0.25, TOLERANCE)


func test_swapping_a_part_of_the_biome_shows_the_new_part() -> void:
	var fainter: DepthConfig = DepthConfig.new()
	fainter.strength = 0.5

	_config.set_value(&"depth", fainter)

	assert_float(Parameters.read(Parameters.DEPTH_STRENGTH)).is_equal_approx(0.5, TOLERANCE)


func test_taking_a_part_out_of_the_biome_hides_it() -> void:
	_config.set_value(&"depth", null)

	assert_bool(_depth.visible).is_false()


func test_applying_no_biome_hides_every_part() -> void:
	_biome.apply(null)

	for part: Node in _biome.get_children():
		assert_bool((part as Node3D).visible).is_false()


func test_a_biome_that_was_replaced_is_no_longer_listened_to() -> void:
	_biome.apply(BiomeConfig.new())

	assert_array(_config.changed.get_connections()).is_empty()
	assert_array(_config.depth.changed.get_connections()).is_empty()
