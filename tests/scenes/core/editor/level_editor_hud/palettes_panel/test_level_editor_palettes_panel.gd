extends GdUnitTestSuite
## LevelEditorPalettesPanel: it lists the saved palettes and the game's, each with its
## picture, shows what can be done with the picked one, says the palette to apply and
## deletes one through its library. EDIT-13, ARC-21.

const Parameters := preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const Stage := preload(
	"res://tests/scenes/core/editor/level_editor_hud/palettes_panel/palettes_panel_stage.gd"
)

var _stage: Stage


func before_test() -> void:
	_stage = Stage.new(self)
	await _stage.settle()


func after_test() -> void:
	_stage.clean_up()


func test_it_lists_the_saved_palettes_and_the_game_s() -> void:
	assert_array(_stage.ids()).is_equal([&"dusk", &"moon"])
	assert_str(_stage.item(&"moon").title).is_equal("Moon")


func test_its_browser_has_no_filter_and_stars_none() -> void:
	assert_dict(_stage.panel.get_browser().filters).is_empty()
	assert_bool(_stage.panel.get_browser().has_starred).is_false()


func test_a_picked_palette_is_there_to_be_changed_whoever_made_it() -> void:
	for id: StringName in [&"dusk", &"moon"]:
		_stage.status.picked_id = id
		await _stage.settle()

		var rename: Control = _stage.panel.get_browser().get_node("%Rename")
		assert_bool(rename.is_visible_in_tree()).is_true()
		assert_bool(_stage.shows("Swatches")).is_true()
		assert_bool(_stage.shows("Apply")).is_true()
		assert_bool(_stage.shows("Save")).is_false()


func test_every_palette_listed_is_given_its_picture() -> void:
	for id: StringName in _stage.ids():
		assert_bool(_stage.item(id).needs_picture()).is_false()


func test_the_game_shows_its_biome_again_after_the_pictures_are_drawn() -> void:
	_stage.biome.sky.set_value(&"top_color", Color("#123456"))
	_stage.biome.fog.set_value(&"strength", 0.7)
	_stage.biome.depth.set_value(&"strength", 0.4)
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	await _stage.settle()

	var sky: ShaderMaterial = BiomeSky.ENVIRONMENT.sky.sky_material
	assert_that(sky.get_shader_parameter(&"top_color")).is_equal(Color("#123456"))
	assert_float(Parameters.read(Parameters.FOG_STRENGTH)).is_equal_approx(0.7, 0.001)
	assert_float(Parameters.read(Parameters.DEPTH_STRENGTH)).is_equal_approx(0.4, 0.001)


func test_given_the_biome_the_game_shows_it_puts_that_one_back() -> void:
	var shown: BiomeConfig = Stage.new_biome("Shown")
	shown.fog.strength = 0.2
	_stage.panel.shown_biome = shown
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	await _stage.settle()

	assert_float(Parameters.read(Parameters.FOG_STRENGTH)).is_equal_approx(0.2, 0.001)


func test_a_press_on_a_palette_picks_it_in_its_status() -> void:
	var cell: UiThumbnail = _stage.panel.get_browser().get_cell(_stage.ids().find(&"moon"))

	_stage.tap(cell)

	assert_str(_stage.status.picked_id).is_equal("moon")


func test_with_no_palette_picked_it_shows_nothing_of_one() -> void:
	assert_bool(_stage.panel.get_details().is_visible_in_tree()).is_false()


func test_applying_says_the_palette_and_changes_no_biome() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()
	var before: Color = _stage.biome.palette.flag_color

	await _stage.press("Apply")

	assert_int(_stage.applied.size()).is_equal(1)
	assert_that(_stage.applied[0].colours[Stage.FLAG]).is_equal(Stage.DUSK_FLAG)
	assert_that(_stage.biome.palette.flag_color).is_equal(before)


func test_the_palette_the_biome_has_the_colours_of_is_in_use() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()
	var state: UiChip = _stage.panel.get_browser().get_node("%PickedState")
	assert_bool(state.is_visible_in_tree()).is_false()

	_stage.biome.palette.set_value(&"flag_color", Stage.DUSK_FLAG)

	assert_bool(state.is_visible_in_tree()).is_true()
	assert_str(_stage.item(&"dusk").note).contains(LevelEditorPaletteBrowserItem.NOTE_IN_USE)


func test_a_press_on_a_colour_picks_it_in_its_status() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()

	var swatch: UiColourSwatch = _stage.panel.get_details().get_swatch(Stage.FLAG)
	_stage.tap(swatch)

	assert_str(_stage.status.picked_colour).is_equal(Stage.FLAG)


func test_a_delete_is_asked_again_and_then_takes_the_palette_away() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()

	_stage.panel.get_browser().item_delete_requested.emit(&"dusk")
	await _stage.settle()

	assert_bool(_stage.library.is_saved(&"dusk")).is_true()
	assert_bool(_stage.shows("Apply")).is_false()

	await _stage.press("DeleteYes")

	assert_bool(_stage.library.is_saved(&"dusk")).is_false()
	assert_array(_stage.ids()).is_equal([&"moon"])
	assert_str(_stage.status.picked_id).is_empty()


func test_a_delete_not_meant_keeps_the_palette() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()
	_stage.panel.get_browser().item_delete_requested.emit(&"dusk")
	await _stage.settle()

	await _stage.press("DeleteNo")

	assert_bool(_stage.library.is_saved(&"dusk")).is_true()
	assert_bool(_stage.shows("Apply")).is_true()


func test_closed_after_a_picture_was_asked_for_it_does_not_draw_it() -> void:
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()

	_stage.status.is_open = false
	await _stage.settle()

	var waiting: int = 0
	for id: StringName in _stage.ids():
		if _stage.item(id).needs_picture():
			waiting += 1
	assert_int(waiting).is_equal(1)


func test_it_shows_only_while_its_status_is_open() -> void:
	_stage.status.is_open = false

	assert_bool(_stage.panel.visible).is_false()
