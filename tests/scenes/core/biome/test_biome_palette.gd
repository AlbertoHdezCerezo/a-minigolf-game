extends GdUnitTestSuite
## BiomePalette: every colour of a palette has a global shader parameter of the same name to
## be written to, and the part is left out of a biome without a palette. The writes themselves
## cannot be read back without a screen (the headless RenderingServer returns null), so no
## test checks them until a surface shader reads the palette (#18). ART-01, ARC-16.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/biome/biome.tscn")
const SETTING_PREFIX: String = "shader_globals/"

var _palette: BiomePalette
var _biome: BiomeConfig


func before_test() -> void:
	var scene: Node = auto_free(BIOME_SCENE.instantiate())
	add_child(scene)
	_palette = scene.get_node(^"Palette")
	_biome = BiomeConfig.new()
	_biome.palette = PaletteConfig.new()


func test_every_colour_of_the_palette_has_a_parameter() -> void:
	for property: Dictionary in _biome.palette.get_editable_properties():
		var setting: String = property["name"]

		(
			assert_bool(BiomePalette.PARAMETERS.has(StringName(setting)))
			. override_failure_message("%s is written to no parameter" % setting)
			. is_true()
		)


func test_every_parameter_is_a_colour_of_the_palette_declared_in_the_project() -> void:
	for parameter: StringName in BiomePalette.PARAMETERS:
		assert_bool(_biome.palette.get(parameter) is Color).is_true()
		assert_bool(ProjectSettings.has_setting(SETTING_PREFIX + parameter)).is_true()


func test_apply_shows_the_part_under_a_biome_with_a_palette() -> void:
	_palette.apply(BiomeConfig.new())

	_palette.apply(_biome)

	assert_bool(_palette.visible).is_true()


func test_a_biome_without_a_palette_leaves_the_part_out() -> void:
	_palette.apply(BiomeConfig.new())

	assert_bool(_palette.visible).is_false()
