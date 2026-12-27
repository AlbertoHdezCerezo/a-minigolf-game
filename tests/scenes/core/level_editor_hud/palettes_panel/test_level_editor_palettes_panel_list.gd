extends GdUnitTestSuite
## LevelEditorPalettesPanel, its list: a palette is copied and deleted from its card, and
## one with changes not saved is marked there. EDIT-13, ARC-21.

const Stage := preload(
	"res://tests/scenes/core/level_editor_hud/palettes_panel/palettes_panel_stage.gd"
)

var _stage: Stage


func before_test() -> void:
	_stage = Stage.new(self)
	await _stage.settle()


func after_test() -> void:
	_stage.clean_up()


func test_a_palette_with_changes_not_saved_is_marked_in_the_list() -> void:
	var index: int = _stage.ids().find(&"dusk")
	assert_bool(_stage.panel.get_browser().get_cell(index).is_changed).is_false()

	var dusk: ColourPalette = _stage.library.read(&"dusk").value
	_stage.status.set_draft(&"dusk", dusk)
	await _stage.settle()

	assert_bool(_stage.panel.get_browser().get_cell(index).is_changed).is_true()


func test_a_copy_asked_in_the_list_starts_a_palette_from_that_one() -> void:
	_stage.panel.get_browser().item_copy_requested.emit(&"moon")
	await _stage.settle()

	assert_str(_stage.status.picked_id).is_equal("moon_copy")
	assert_that(_stage.status.drafts[&"moon_copy"].colours[Stage.FLAG]).is_equal(Stage.MOON_FLAG)


func test_only_a_palette_of_the_player_can_be_deleted_in_the_list() -> void:
	var browser: UiBrowserPanel = _stage.panel.get_browser()

	assert_bool(browser.get_cell(_stage.ids().find(&"dusk")).can_be_deleted).is_true()
	assert_bool(browser.get_cell(_stage.ids().find(&"moon")).can_be_deleted).is_false()
	assert_bool(browser.get_cell(_stage.ids().find(&"moon")).can_be_copied).is_true()


func test_a_delete_asked_in_the_list_picks_the_palette_and_asks_first() -> void:
	_stage.panel.get_browser().item_delete_requested.emit(&"dusk")
	await _stage.settle()

	assert_str(_stage.status.picked_id).is_equal("dusk")
	assert_bool(_stage.shows("Asking")).is_true()
	assert_bool(_stage.library.is_saved(&"dusk")).is_true()

	await _stage.press("DeleteYes")

	assert_bool(_stage.library.is_saved(&"dusk")).is_false()
	assert_array(_stage.ids()).not_contains([&"dusk"])


func test_deleting_a_palette_never_saved_drops_its_changes() -> void:
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	await _stage.settle()
	var id: StringName = _stage.status.picked_id

	_stage.panel.get_browser().item_delete_requested.emit(id)
	await _stage.settle()
	await _stage.press("DeleteYes")

	assert_bool(id in _stage.status.drafts).is_false()
	assert_array(_stage.ids()).not_contains([id])


func test_a_palette_of_the_game_saved_over_is_deleted_back_to_the_game_s() -> void:
	_stage.status.picked_id = &"moon"
	await _stage.settle()
	_stage.panel.get_details().colour_changed.emit(Stage.FLAG, Color("#AABBCC"))
	await _stage.settle()
	await _stage.press("Save")
	var browser: UiBrowserPanel = _stage.panel.get_browser()
	assert_bool(browser.get_cell(_stage.ids().find(&"moon")).can_be_deleted).is_true()

	browser.item_delete_requested.emit(&"moon")
	await _stage.settle()
	await _stage.press("DeleteYes")

	assert_bool(_stage.library.is_saved(&"moon")).is_false()
	assert_array(_stage.ids()).contains([&"moon"])
	assert_that(_stage.item(&"moon").palette.colours[Stage.FLAG]).is_equal(Stage.MOON_FLAG)
	assert_bool(browser.get_cell(_stage.ids().find(&"moon")).can_be_deleted).is_false()


func test_a_copy_of_a_palette_with_no_name_is_called_as_a_new_one() -> void:
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	await _stage.settle()
	var id: StringName = _stage.status.picked_id
	_stage.status.drafts[id].resource_name = ""

	_stage.panel.get_browser().item_copy_requested.emit(id)

	var copy: ColourPalette = _stage.status.drafts[_stage.status.picked_id]
	assert_str(copy.resource_name).is_equal(LevelEditorPalettesPanel.NEW_NAME)
