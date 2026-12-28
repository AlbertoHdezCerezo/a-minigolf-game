extends GdUnitTestSuite
## LevelEditorHud, the biome: its button is called by the level's biome and opens the
## biomes panel under it, over the layers; the palettes panel takes its place when asked
## and gives its palette to the picked biome; and a browser panel keeps the inks of a
## card whatever the sky. ARC-21, EDIT-13.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const HUD: PackedScene = preload("res://scenes/core/level_editor_hud/level_editor_hud.tscn")

var _hud: LevelEditorHud
var _screen: FakeTouchScreen


func before_test() -> void:
	_hud = auto_free(HUD.instantiate())
	add_child(_hud)
	# The biomes of the game alone, whatever is saved on this device.
	_hud.get_biomes_panel().library = BiomeLibrary.new(
		PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY])
	)
	_screen = FakeTouchScreen.new(get_viewport())
	# The containers give the buttons their places on the next frame.
	await get_tree().process_frame


func test_its_biome_button_is_called_by_the_biome_of_the_level() -> void:
	_hud.biome_id = &"moon_harbour"

	assert_str(_biome_button().text).is_equal("Moon harbour")


func test_a_press_on_the_biome_opens_the_biomes_panel_and_another_closes_it() -> void:
	assert_bool(_hud.get_biomes_panel().visible).is_false()

	_screen.tap(0, _biome_button().get_global_rect().get_center())
	assert_bool(_hud.get_biomes_panel().visible).is_true()

	_screen.tap(0, _biome_button().get_global_rect().get_center())
	assert_bool(_hud.get_biomes_panel().visible).is_false()


func test_the_layers_are_out_of_the_way_while_a_panel_is_open() -> void:
	assert_bool(_hud.get_layers().is_visible_in_tree()).is_true()

	_hud.get_biomes_panel().status.is_open = true
	assert_bool(_hud.get_layers().is_visible_in_tree()).is_false()

	_hud.get_biomes_panel().status.is_open = false
	assert_bool(_hud.get_layers().is_visible_in_tree()).is_true()


func test_a_browser_panel_has_the_inks_of_a_card_whatever_the_sky() -> void:
	var browser: UiBrowserPanel = _hud.get_biomes_panel().get_browser()
	_hud.background = Color.BLACK
	var over_dark: Color = UiThemeConfig.ink_in(browser, UiThemeConfig.INK_MAIN)

	_hud.background = Color.WHITE

	assert_that(UiThemeConfig.ink_in(browser, UiThemeConfig.INK_MAIN)).is_equal(over_dark)
	assert_that(UiThemeConfig.ink_in(_hud, UiThemeConfig.INK_MAIN)).is_not_equal(over_dark)


func test_a_biome_asked_for_the_level_is_said_and_is_then_the_level_s() -> void:
	var used: Array[StringName] = []
	_hud.biome_used.connect(func(id: StringName) -> void: used.append(id))

	_hud.get_biomes_panel().biome_used.emit(&"ember_canyon")

	assert_array(used).is_equal([&"ember_canyon"])
	assert_str(_hud.biome_id).is_equal("ember_canyon")
	assert_str(_biome_button().text).is_equal("Ember canyon")


func test_the_biome_of_the_level_is_said_when_it_is_another() -> void:
	var said: Array[BiomeConfig] = []
	_hud.biome_changed.connect(func(biome: BiomeConfig) -> void: said.append(biome))

	_hud.biome_id = &"coral_cliff"

	assert_int(said.size()).is_equal(1)
	assert_str(said[0].resource_name).is_equal("Coral cliff")


func test_the_palettes_take_the_place_of_the_biomes_on_the_picked_biome() -> void:
	var biomes: LevelEditorBiomesPanel = _hud.get_biomes_panel()
	biomes.status.is_open = true
	biomes.status.picked_id = &"coral_cliff"

	biomes.palettes_requested.emit()

	assert_bool(biomes.visible).is_false()
	assert_bool(_hud.get_palettes_panel().visible).is_true()
	assert_object(_hud.get_palettes_panel().biome).is_same(biomes.get_picked_biome())


func test_a_palette_applied_goes_to_the_picked_biome_and_the_biomes_show_again() -> void:
	var biomes: LevelEditorBiomesPanel = _hud.get_biomes_panel()
	biomes.status.picked_id = &"coral_cliff"
	biomes.palettes_requested.emit()
	var palette: ColourPalette = ColourPalette.of(biomes.get_picked_biome())
	palette.colours[&"palette/flag_color"] = Color("#102030")

	_hud.get_palettes_panel().palette_applied.emit(palette)

	assert_that(biomes.get_picked_biome().palette.flag_color).is_equal(Color("#102030"))
	assert_bool(biomes.visible).is_true()
	assert_bool(_hud.get_palettes_panel().visible).is_false()


func test_a_press_on_the_biome_goes_back_from_the_palettes_to_the_biomes() -> void:
	_hud.get_biomes_panel().palettes_requested.emit()

	_screen.tap(0, _biome_button().get_global_rect().get_center())

	assert_bool(_hud.get_biomes_panel().visible).is_true()
	assert_bool(_hud.get_palettes_panel().visible).is_false()


func _biome_button() -> UiButton:
	return _hud.get_node("%Biome")
