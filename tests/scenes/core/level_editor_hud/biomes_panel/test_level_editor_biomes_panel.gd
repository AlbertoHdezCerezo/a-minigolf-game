extends GdUnitTestSuite
## LevelEditorBiomesPanel: it lists the saved biomes and the game's, each with its
## picture, shows what can be done with the picked one, says the biome to use and the one
## the level has, and deletes one through its library. EDIT-13, ARC-21.

const Parameters := preload("res://scenes/core/biome/biome_shader_parameters.gd")
const Stage := preload(
	"res://tests/scenes/core/level_editor_hud/biomes_panel/biomes_panel_stage.gd"
)

var _stage: Stage


func before_test() -> void:
	_stage = Stage.new(self)
	await _stage.settle()


func after_test() -> void:
	_stage.clean_up()


func test_it_lists_the_saved_biomes_and_the_game_s() -> void:
	assert_array(_stage.ids()).is_equal([&"dusk", &"moon"])
	assert_str(_stage.item(&"moon").title).is_equal("Moon")


func test_its_browser_has_no_filter_and_stars_none() -> void:
	assert_dict(_stage.panel.get_browser().filters).is_empty()
	assert_bool(_stage.panel.get_browser().has_starred).is_false()


func test_a_picked_biome_is_there_to_be_changed_whoever_made_it() -> void:
	for id: StringName in [&"dusk", &"moon"]:
		await _stage.pick(id)

		var rename: Control = _stage.panel.get_browser().get_node("%Rename")
		assert_bool(rename.is_visible_in_tree()).is_true()
		assert_bool(_stage.shows("Swatches")).is_true()
		assert_bool(_stage.shows("Use")).is_true()
		assert_bool(_stage.shows("Save")).is_false()


func test_with_no_biome_picked_it_shows_nothing_of_one() -> void:
	assert_bool(_stage.panel.get_details().is_visible_in_tree()).is_false()


func test_every_biome_listed_is_given_its_picture() -> void:
	for id: StringName in _stage.ids():
		assert_bool(_stage.item(id).needs_picture()).is_false()


func test_a_closed_panel_draws_no_picture_until_it_opens() -> void:
	_stage.status.is_open = false
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	await _stage.settle()
	assert_bool(_stage.item(&"new_biome").needs_picture()).is_true()

	_stage.status.is_open = true
	await _stage.settle()

	assert_bool(_stage.item(&"new_biome").needs_picture()).is_false()


func test_the_game_shows_the_level_s_biome_again_after_the_pictures_are_drawn() -> void:
	await _stage.pick(&"dusk")
	_stage.panel.get_details().setting_changed.emit(&"fog", &"strength", 0.3)
	await _stage.settle()

	var level: BiomeConfig = _stage.panel.get_level_biome()
	assert_that(Parameters.read(Parameters.FOG_STRENGTH)).is_equal(level.fog.strength)
	var flag: Color = Parameters.read(Parameters.FLAG_COLOR)
	assert_bool(flag.is_equal_approx(Stage.MOON_FLAG)).is_true()


func test_a_press_on_a_biome_picks_it_in_its_status() -> void:
	var cell: UiThumbnail = _stage.panel.get_browser().get_cell(_stage.ids().find(&"moon"))

	_stage.tap(cell)

	assert_str(_stage.status.picked_id).is_equal("moon")


func test_using_a_biome_says_its_id() -> void:
	await _stage.pick(&"dusk")

	await _stage.press("Use")

	assert_array(_stage.used).is_equal([&"dusk"])


func test_the_biome_the_level_has_is_in_use_and_cannot_be_used_again() -> void:
	await _stage.pick(&"moon")

	assert_str(_stage.item(&"moon").note).is_equal(LevelEditorBiomeBrowserItem.NOTE_IN_USE)
	assert_str(_stage.item(&"dusk").note).is_empty()
	var use: UiButton = _stage.panel.get_details().get_node("%Use")
	assert_bool(use.is_disabled).is_true()
	assert_str(use.text).is_equal(LevelEditorBiomeDetails.IN_USE)


func test_it_says_the_biome_the_level_has_when_it_is_told_another() -> void:
	_stage.level_biomes.clear()

	_stage.panel.used_id = &"dusk"

	assert_int(_stage.level_biomes.size()).is_equal(1)
	assert_str(_stage.level_biomes[0].resource_name).is_equal("Dusk")
	assert_object(_stage.panel.get_level_biome()).is_same(_stage.level_biomes[0])


func test_a_press_on_a_part_shows_it_and_keeps_it_in_its_status() -> void:
	await _stage.pick(&"dusk")
	var sections: UiChoice = _stage.panel.get_details().get_node("%Sections")

	_stage.tap(sections.get_button(LevelEditorBiomeDetails.Section.LIGHT))
	await _stage.settle()

	assert_int(_stage.status.picked_section).is_equal(LevelEditorBiomeDetails.Section.LIGHT)
	assert_bool(_stage.shows("Light")).is_true()
	assert_bool(_stage.shows("Colours")).is_false()


func test_a_press_on_a_colour_picks_it_in_its_status() -> void:
	await _stage.pick(&"dusk")

	_stage.tap(_stage.panel.get_details().get_swatch(Stage.FLAG))

	assert_str(_stage.status.picked_colour).is_equal(Stage.FLAG)


func test_asking_for_the_palettes_is_said() -> void:
	var asked: Array[bool] = []
	_stage.panel.palettes_requested.connect(func() -> void: asked.append(true))
	await _stage.pick(&"dusk")

	await _stage.press("Palettes")

	assert_int(asked.size()).is_equal(1)


func test_a_delete_is_asked_again_and_then_takes_the_biome_away() -> void:
	await _stage.pick(&"dusk")

	_stage.panel.get_browser().item_delete_requested.emit(&"dusk")
	await _stage.settle()

	assert_bool(_stage.library.is_saved(&"dusk")).is_true()
	assert_bool(_stage.shows("Use")).is_false()

	await _stage.press("DeleteYes")

	assert_bool(_stage.library.is_saved(&"dusk")).is_false()
	assert_array(_stage.ids()).is_equal([&"moon"])
	assert_str(_stage.status.picked_id).is_empty()


func test_a_delete_not_meant_keeps_the_biome() -> void:
	await _stage.pick(&"dusk")
	_stage.panel.get_browser().item_delete_requested.emit(&"dusk")
	await _stage.settle()

	await _stage.press("DeleteNo")

	assert_bool(_stage.library.is_saved(&"dusk")).is_true()
	assert_bool(_stage.shows("Use")).is_true()


func test_a_biome_of_the_game_and_the_one_the_level_has_cannot_be_deleted() -> void:
	assert_bool(_stage.item(&"moon").can_be_deleted).is_false()
	assert_bool(_stage.item(&"dusk").can_be_deleted).is_true()

	_stage.panel.used_id = &"dusk"

	assert_bool(_stage.item(&"dusk").can_be_deleted).is_false()


func test_it_shows_only_while_its_status_is_open() -> void:
	_stage.status.is_open = false

	assert_bool(_stage.panel.visible).is_false()
