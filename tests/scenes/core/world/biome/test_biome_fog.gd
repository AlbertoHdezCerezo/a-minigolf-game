extends GdUnitTestSuite
## BiomeFog: it gives the world shaders the fog's strength and heights, and switches the fog
## off when the biome has none, or has no sky to fade into. SCN-06, ARC-16.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/world/biome/biome.tscn")
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const SETTING_PREFIX: String = "shader_globals/"

var _fog: BiomeFog
var _biome: BiomeConfig


func before_test() -> void:
	var scene: Node = auto_free(BIOME_SCENE.instantiate())
	add_child(scene)
	_fog = scene.get_node(^"Fog")
	_biome = BiomeConfig.new()
	_biome.sky = SkyConfig.new()
	_biome.fog = FogConfig.new()


func test_apply_gives_the_shaders_every_setting_of_the_fog() -> void:
	_biome.fog.strength = 0.5
	_biome.fog.top = -3.0
	_biome.fog.bottom = -7.0

	_fog.apply(_biome)

	assert_float(Parameters.read(Parameters.FOG_STRENGTH)).is_equal(0.5)
	assert_float(Parameters.read(Parameters.FOG_TOP)).is_equal(-3.0)
	assert_float(Parameters.read(Parameters.FOG_BOTTOM)).is_equal(-7.0)


func test_a_live_edit_shows_at_once() -> void:
	_fog.apply(_biome)

	_biome.fog.set_value(&"top", -4.0)

	assert_float(Parameters.read(Parameters.FOG_TOP)).is_equal(-4.0)


func test_shifted_it_lies_part_of_the_way_to_other_heights() -> void:
	_biome.fog.top = -2.0
	_biome.fog.bottom = -6.0
	_fog.apply(_biome)

	_fog.shift(Vector2(0.0, -1.0), 0.5, 0.25)

	assert_float(Parameters.read(Parameters.FOG_TOP)).is_equal_approx(-0.75, 0.0001)
	assert_float(Parameters.read(Parameters.FOG_BOTTOM)).is_equal_approx(-3.25, 0.0001)


func test_a_biome_without_fog_has_none() -> void:
	_fog.apply(_biome)
	_biome.fog = null

	_fog.apply(_biome)

	assert_float(Parameters.read(Parameters.FOG_STRENGTH)).is_equal(0.0)


func test_a_biome_with_fog_but_no_sky_has_none() -> void:
	_fog.apply(_biome)
	_biome.sky = null

	_fog.apply(_biome)

	assert_float(Parameters.read(Parameters.FOG_STRENGTH)).is_equal(0.0)


func test_a_scene_without_a_biome_has_no_fog() -> void:
	var declared: Variant = ProjectSettings.get_setting(SETTING_PREFIX + Parameters.FOG_STRENGTH)

	assert_float(declared["value"]).is_equal(0.0)


func test_the_fog_starts_above_where_it_is_complete() -> void:
	assert_float(_biome.fog.top).is_greater(_biome.fog.bottom)
