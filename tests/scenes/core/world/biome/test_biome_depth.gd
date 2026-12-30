extends GdUnitTestSuite
## BiomeDepth: it gives the world shaders the darkening of the walls, and switches it off
## when the biome has none. SCN-05, ART-01, ARC-16.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/world/biome/biome.tscn")
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const SETTING_PREFIX: String = "shader_globals/"

var _depth: BiomeDepth
var _biome: BiomeConfig


func before_test() -> void:
	var scene: Node = auto_free(BIOME_SCENE.instantiate())
	add_child(scene)
	_depth = scene.get_node(^"Depth")
	_biome = BiomeConfig.new()
	_biome.depth = DepthConfig.new()


func test_apply_gives_the_shaders_every_setting_of_the_depth() -> void:
	_biome.depth.strength = 0.75
	_biome.depth.color = Color.RED
	_biome.depth.top_height = -1.5
	_biome.depth.distance = 4.0

	_depth.apply(_biome)

	assert_float(Parameters.read(Parameters.DEPTH_STRENGTH)).is_equal(0.75)
	assert_that(Parameters.read(Parameters.DEPTH_COLOR)).is_equal(Color.RED)
	assert_float(Parameters.read(Parameters.DEPTH_TOP_HEIGHT)).is_equal(-1.5)
	assert_float(Parameters.read(Parameters.DEPTH_DISTANCE)).is_equal(4.0)


func test_a_live_edit_shows_at_once() -> void:
	_depth.apply(_biome)

	_biome.depth.set_value(&"strength", 0.25)

	assert_float(Parameters.read(Parameters.DEPTH_STRENGTH)).is_equal(0.25)


func test_a_biome_without_depth_has_flat_walls() -> void:
	_depth.apply(_biome)

	_depth.apply(BiomeConfig.new())

	assert_float(Parameters.read(Parameters.DEPTH_STRENGTH)).is_equal(0.0)


func test_a_scene_without_a_biome_has_flat_walls() -> void:
	var declared: Variant = ProjectSettings.get_setting(SETTING_PREFIX + Parameters.DEPTH_STRENGTH)

	assert_float(declared["value"]).is_equal(0.0)
