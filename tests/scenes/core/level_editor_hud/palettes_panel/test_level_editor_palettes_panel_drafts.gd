extends GdUnitTestSuite
## LevelEditorPalettesPanel, the changes: a palette being made or changed is a draft in
## its status, kept while another is looked at, marked colour by colour, never applied, and
## saved through its library or given up. EDIT-13, ARC-21.

const Stage := preload(
	"res://tests/scenes/core/level_editor_hud/palettes_panel/palettes_panel_stage.gd"
)

var _stage: Stage


func before_test() -> void:
	_stage = Stage.new(self)
	await _stage.settle()


func after_test() -> void:
	_stage.clean_up()


func test_a_first_change_makes_a_draft_and_takes_the_apply_away() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()
	assert_dict(_stage.status.drafts).is_empty()

	_stage.panel.get_details().name_edited.emit("Dusk two")
	await _stage.settle()

	assert_array(_stage.status.drafts.keys()).is_equal([&"dusk"])
	assert_bool(_stage.shows("Apply")).is_false()
	assert_bool(_stage.shows("Save")).is_true()
	assert_bool(_stage.shows("Cancel")).is_true()


func test_a_palette_changed_back_to_what_is_saved_has_no_changes_left() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()
	_stage.panel.get_details().name_edited.emit("Dusk two")

	_stage.panel.get_details().name_edited.emit("Dusk")
	await _stage.settle()

	assert_dict(_stage.status.drafts).is_empty()
	assert_bool(_stage.shows("Apply")).is_true()


func test_a_palette_of_the_game_is_changed_and_saved_as_any_other() -> void:
	_stage.status.picked_id = &"moon"
	await _stage.settle()
	_stage.panel.get_details().colour_changed.emit(Stage.FLAG, Color("#AABBCC"))
	await _stage.settle()

	await _stage.press("Save")

	var kept: ColourPalette = _stage.library.read(&"moon").value
	assert_that(kept.colours[Stage.FLAG]).is_equal(Color("#AABBCC"))
	assert_dict(_stage.status.drafts).is_empty()


func test_a_changed_colour_is_kept_in_the_draft_and_marked_and_the_file_stays() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()

	_stage.status.picked_colour = Stage.FLAG
	_stage.panel.get_details().colour_changed.emit(Stage.FLAG, Color("#AABBCC"))

	assert_that(_stage.status.drafts[&"dusk"].colours[Stage.FLAG]).is_equal(Color("#AABBCC"))
	assert_bool(_stage.panel.get_details().get_swatch(Stage.FLAG).is_changed).is_true()
	assert_bool(_stage.panel.get_details().get_swatch(&"sky/top_color").is_changed).is_false()
	assert_bool(_stage.shows("Picker")).is_true()
	var kept: ColourPalette = _stage.library.read(&"dusk").value
	assert_that(kept.colours[Stage.FLAG]).is_equal(Stage.DUSK_FLAG)


func test_a_changed_colour_is_put_back_as_it_was_saved() -> void:
	_stage.status.picked_id = &"dusk"
	_stage.status.picked_colour = Stage.FLAG
	await _stage.settle()
	_stage.panel.get_details().colour_changed.emit(Stage.FLAG, Color("#AABBCC"))
	await _stage.settle()

	await _stage.press("PutBack")

	assert_dict(_stage.status.drafts).is_empty()
	assert_bool(_stage.panel.get_details().get_swatch(Stage.FLAG).is_changed).is_false()
	assert_bool(_stage.shows("PutBack")).is_false()


func test_the_changes_of_a_palette_are_kept_while_another_is_looked_at() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()
	_stage.panel.get_details().colour_changed.emit(Stage.FLAG, Color("#AABBCC"))

	_stage.status.picked_id = &"moon"
	await _stage.settle()
	assert_bool(_stage.shows("Apply")).is_true()
	_stage.status.picked_id = &"dusk"
	await _stage.settle()

	assert_that(_stage.status.drafts[&"dusk"].colours[Stage.FLAG]).is_equal(Color("#AABBCC"))
	assert_bool(_stage.shows("Apply")).is_false()
	assert_bool(_stage.shows("Save")).is_true()
	assert_str(_stage.item(&"dusk").note).contains(LevelEditorPaletteBrowserItem.NOTE_NOT_SAVED)


func test_saving_writes_the_changes_and_drops_the_draft() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()
	_stage.panel.get_details().colour_changed.emit(Stage.FLAG, Color("#AABBCC"))
	_stage.panel.get_details().name_edited.emit("Dusk two")
	await _stage.settle()

	await _stage.press("Save")

	var kept: ColourPalette = _stage.library.read(&"dusk").value
	assert_that(kept.colours[Stage.FLAG]).is_equal(Color("#AABBCC"))
	assert_str(kept.resource_name).is_equal("Dusk two")
	assert_dict(_stage.status.drafts).is_empty()
	assert_bool(_stage.shows("Apply")).is_true()
	assert_str(_stage.item(&"dusk").title).is_equal("Dusk two")


func test_a_palette_with_no_name_is_not_saved() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()
	_stage.panel.get_details().name_edited.emit(" ")
	await _stage.settle()

	await _stage.press("Save")

	assert_array(_stage.status.drafts.keys()).is_equal([&"dusk"])
	var kept: ColourPalette = _stage.library.read(&"dusk").value
	assert_str(kept.resource_name).is_equal("Dusk")


func test_cancelling_gives_the_changes_up() -> void:
	_stage.status.picked_id = &"dusk"
	await _stage.settle()
	_stage.panel.get_details().colour_changed.emit(Stage.FLAG, Color("#AABBCC"))
	await _stage.settle()

	await _stage.press("Cancel")

	assert_dict(_stage.status.drafts).is_empty()
	assert_that(_stage.panel.get_details().palette.colours[Stage.FLAG]).is_equal(Stage.DUSK_FLAG)
	assert_bool(_stage.shows("Apply")).is_true()


func test_a_new_palette_is_a_draft_with_the_colours_of_the_biome_until_it_is_saved() -> void:
	_stage.biome.palette.flag_color = Color("#778899")

	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	await _stage.settle()

	var id: StringName = _stage.status.picked_id
	assert_str(id).is_equal("new_palette")
	assert_that(_stage.status.drafts[id].colours[Stage.FLAG]).is_equal(Color("#778899"))
	assert_array(_stage.ids()).contains([id])
	assert_bool(_stage.library.is_saved(id)).is_false()

	await _stage.press("Save")

	assert_bool(_stage.library.is_saved(id)).is_true()
	assert_dict(_stage.status.drafts).is_empty()


func test_a_second_new_palette_takes_an_id_of_its_own() -> void:
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()

	assert_array(_stage.status.drafts.keys()).is_equal([&"new_palette", &"new_palette_2"])


func test_a_new_palette_cancelled_is_gone() -> void:
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	await _stage.settle()

	await _stage.press("Cancel")

	assert_array(_stage.ids()).is_equal([&"dusk", &"moon"])
	assert_str(_stage.status.picked_id).is_empty()


func test_a_panel_given_a_status_with_changes_not_saved_shows_them() -> void:
	var status := LevelEditorPalettesPanelStatus.new()
	status.is_open = true
	var draft: ColourPalette = ColourPalette.of(Stage.new_biome("Draft"))
	draft.resource_name = "Draft"
	status.set_draft(&"draft", draft)
	status.picked_id = &"draft"
	var panel: LevelEditorPalettesPanel = auto_free(Stage.SCENE.instantiate())
	panel.status = status

	_stage.panel.get_parent().add_child(panel)
	await _stage.settle()

	assert_bool(panel.get_details().is_changed).is_true()
	assert_object(panel.get_details().palette).is_same(draft)
