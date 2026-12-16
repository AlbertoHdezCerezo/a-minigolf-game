extends GdUnitTestSuite
## BiomePart: it shows the settings it picks from a biome, shows them again when they change,
## and is left out when the biome has none. The last tests run that contract over every part
## of the Biome scene. ARC-04, DBG-01.

const Fixture := preload("res://tests/scenes/core/biome/test_biome_part_fixture.gd")
const BIOME_SCENE: PackedScene = preload("res://scenes/core/biome/biome.tscn")

var _part: Fixture
var _biome: BiomeConfig


func before_test() -> void:
	_part = auto_free(Fixture.new())
	add_child(_part)
	_biome = _full_biome()


func test_apply_shows_the_settings_it_picks() -> void:
	_part.apply(_biome)

	assert_bool(_part.visible).is_true()
	assert_int(_part.refresh_count).is_equal(1)


func test_apply_leaves_the_part_out_of_a_biome_without_its_settings() -> void:
	_biome.sun = null

	_part.apply(_biome)

	assert_bool(_part.visible).is_false()
	assert_int(_part.leave_out_count).is_equal(1)
	assert_int(_part.refresh_count).is_equal(0)


func test_apply_leaves_the_part_out_of_no_biome() -> void:
	_part.apply(null)

	assert_bool(_part.visible).is_false()
	assert_int(_part.leave_out_count).is_equal(1)


func test_a_change_of_its_settings_shows_them_again() -> void:
	_part.apply(_biome)

	_biome.sun.set_value(&"shadow_blur", 0.5)

	assert_int(_part.refresh_count).is_equal(2)


func test_a_change_of_other_settings_is_ignored() -> void:
	_part.apply(_biome)

	_biome.sky.set_value(&"center_height", 0.3)

	assert_int(_part.refresh_count).is_equal(1)


func test_settings_that_were_replaced_are_no_longer_listened_to() -> void:
	_part.apply(_biome)
	var old_sun: SunConfig = _biome.sun
	_biome.sun = SunConfig.new()

	_part.apply(_biome)

	assert_array(old_sun.changed.get_connections()).is_empty()


func test_a_part_that_was_left_out_shows_again() -> void:
	_part.apply(null)

	_part.apply(_biome)

	assert_bool(_part.visible).is_true()


# Role tests: every part of the Biome scene keeps the contract.


func test_every_part_of_the_biome_scene_shows_under_a_full_biome() -> void:
	var parts: Array[BiomePart] = _scene_parts()

	assert_array(parts).is_not_empty()
	for part: BiomePart in parts:
		part.apply(null)

		part.apply(_biome)

		assert_bool(part.visible).override_failure_message("%s is hidden" % part.name).is_true()


func test_every_part_of_the_biome_scene_is_left_out_of_an_empty_biome() -> void:
	for part: BiomePart in _scene_parts():
		part.apply(BiomeConfig.new())

		assert_bool(part.visible).override_failure_message("%s shows" % part.name).is_false()


func _full_biome() -> BiomeConfig:
	var biome: BiomeConfig = BiomeConfig.new()
	biome.sky = SkyConfig.new()
	biome.ambient = AmbientConfig.new()
	biome.depth = DepthConfig.new()
	biome.sun = SunConfig.new()
	biome.palette = PaletteConfig.new()
	biome.fog = FogConfig.new()
	return biome


func _scene_parts() -> Array[BiomePart]:
	var scene: Node = auto_free(BIOME_SCENE.instantiate())
	add_child(scene)
	var parts: Array[BiomePart] = []
	for child: Node in scene.get_children():
		if child is BiomePart:
			parts.append(child as BiomePart)
	return parts
