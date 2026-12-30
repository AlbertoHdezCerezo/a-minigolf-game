extends GdUnitTestSuite
## BiomePalette: it gives the world shaders every colour of the palette, and is left out of a
## biome without one. ART-01, ARC-16.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/world/biome/biome.tscn")
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")

var _palette: BiomePalette
var _biome: BiomeConfig


func before_test() -> void:
	var scene: Node = auto_free(BIOME_SCENE.instantiate())
	add_child(scene)
	_palette = scene.get_node(^"Palette")
	_biome = BiomeConfig.new()
	_biome.palette = PaletteConfig.new()


func test_apply_gives_the_shaders_every_colour_of_the_palette() -> void:
	var hue: float = 0.0
	for property: Dictionary in _biome.palette.get_editable_properties():
		var setting: StringName = property["name"]
		hue += 0.1
		_biome.palette.set(setting, Color.from_hsv(hue, 1.0, 1.0))

	_palette.apply(_biome)

	# Each colour goes to the parameter of the same name.
	for property: Dictionary in _biome.palette.get_editable_properties():
		var setting: StringName = property["name"]
		(
			assert_that(Parameters.read(setting))
			. override_failure_message("%s was not given to the shaders" % setting)
			. is_equal(_biome.palette.get(setting))
		)


func test_a_live_edit_shows_at_once() -> void:
	_palette.apply(_biome)

	_biome.palette.set_value(&"flag_color", Color.BLUE)

	assert_that(Parameters.read(Parameters.FLAG_COLOR)).is_equal(Color.BLUE)


func test_apply_shows_the_part_under_a_biome_with_a_palette() -> void:
	_palette.apply(BiomeConfig.new())

	_palette.apply(_biome)

	assert_bool(_palette.visible).is_true()


func test_a_biome_without_a_palette_leaves_the_part_out() -> void:
	_palette.apply(BiomeConfig.new())

	assert_bool(_palette.visible).is_false()
