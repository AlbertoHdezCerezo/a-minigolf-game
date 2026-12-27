extends GdUnitTestSuite
## LevelEditorBiomesPanel, the changes: a biome being made or changed is a draft in its
## status, kept while another is looked at, marked setting by setting, never given to the
## level, and saved through its library or given up. The changes of the level's biome are
## said, so they show as they are made. EDIT-13, ARC-21.

const Stage := preload(
	"res://tests/scenes/core/level_editor_hud/biomes_panel/biomes_panel_stage.gd"
)

var _stage: Stage
var _details: LevelEditorBiomeDetails


func before_test() -> void:
	_stage = Stage.new(self)
	_details = _stage.panel.get_details()
	await _stage.settle()


func after_test() -> void:
	_stage.clean_up()


func test_a_first_change_makes_a_draft_and_takes_the_use_away() -> void:
	await _stage.pick(&"dusk")
	assert_dict(_stage.status.drafts).is_empty()

	_stage.panel.get_browser().picked_name_typed.emit(&"dusk", "Dusk two")
	await _stage.settle()

	assert_array(_stage.status.drafts.keys()).is_equal([&"dusk"])
	assert_bool(_stage.shows("Use")).is_false()
	assert_bool(_stage.shows("Save")).is_true()
	assert_bool(_stage.shows("Cancel")).is_true()


func test_a_biome_changed_back_to_what_is_saved_has_no_changes_left() -> void:
	await _stage.pick(&"dusk")
	_details.setting_changed.emit(&"fog", &"strength", 0.3)

	_details.setting_changed.emit(&"fog", &"strength", 1.0)
	await _stage.settle()

	assert_dict(_stage.status.drafts).is_empty()
	assert_bool(_stage.shows("Use")).is_true()


func test_a_changed_colour_is_kept_in_the_draft_and_marked_and_the_file_stays() -> void:
	await _stage.pick(&"dusk")

	_stage.status.picked_colour = Stage.FLAG
	_details.colour_changed.emit(Stage.FLAG, Color("#AABBCC"))

	assert_that(_stage.status.drafts[&"dusk"].palette.flag_color).is_equal(Color("#AABBCC"))
	assert_bool(_details.get_swatch(Stage.FLAG).is_changed).is_true()
	assert_bool(_details.get_swatch(&"sky/top_color").is_changed).is_false()
	assert_bool(_stage.shows("Picker")).is_true()
	var kept: BiomeConfig = _stage.library.read(&"dusk").value
	assert_that(kept.palette.flag_color).is_equal(Stage.DUSK_FLAG)


func test_a_changed_colour_is_put_back_as_it_was_saved() -> void:
	_stage.status.picked_colour = Stage.FLAG
	await _stage.pick(&"dusk")
	_details.colour_changed.emit(Stage.FLAG, Color("#AABBCC"))
	await _stage.settle()

	await _stage.press("PutBack")

	assert_dict(_stage.status.drafts).is_empty()
	assert_bool(_stage.shows("PutBack")).is_false()


func test_a_changed_number_is_kept_in_the_draft_and_marked() -> void:
	await _stage.pick(&"dusk")

	_details.setting_changed.emit(&"sky_shape", &"tilt_degrees", 30.0)

	assert_float(_stage.status.drafts[&"dusk"].sky_shape.tilt_degrees).is_equal(30.0)
	assert_bool(_details.get_setting(&"sky_shape", &"tilt_degrees").is_changed).is_true()
	assert_bool(_details.get_setting(&"sky_shape", &"repeats").is_changed).is_false()
	assert_str(_stage.item(&"dusk").state).is_equal(LevelEditorBiomeBrowserItem.CHANGED_ONE)


func test_another_kind_of_sky_keeps_what_the_kinds_share() -> void:
	await _stage.pick(&"dusk")
	_details.setting_changed.emit(&"sky_shape", &"tilt_degrees", 30.0)

	_details.sky_kind_picked.emit(SkyShapeConfig.Kind.ARCS)

	var shape: SkyShapeConfig = _stage.status.drafts[&"dusk"].sky_shape
	assert_object(shape).is_instanceof(ArcsSkyShapeConfig)
	assert_float(shape.tilt_degrees).is_equal(30.0)


func test_a_sky_design_picked_gives_the_biome_its_shape() -> void:
	await _stage.pick(&"dusk")

	_details.sky_design_picked.emit(&"rays")
	await _stage.settle()

	var shape: SkyShapeConfig = _stage.status.drafts[&"dusk"].sky_shape
	assert_object(shape).is_instanceof(RaysSkyShapeConfig)
	assert_float(shape.get_curve()).is_equal_approx(0.8, 0.0001)
	var design: UiSelect = _details.get_node("%Design")
	assert_str(design.options[design.picked_index]).is_equal("Rays")


func test_a_palette_applied_gives_the_picked_biome_its_colours_as_a_change() -> void:
	await _stage.pick(&"dusk")
	var palette: ColourPalette = ColourPalette.of(Stage.new_biome("Other"))
	palette.colours[Stage.FLAG] = Color("#AABBCC")

	_stage.panel.apply_palette(palette)

	assert_that(_stage.status.drafts[&"dusk"].palette.flag_color).is_equal(Color("#AABBCC"))
	var kept: BiomeConfig = _stage.library.read(&"dusk").value
	assert_that(kept.palette.flag_color).is_equal(Stage.DUSK_FLAG)


func test_the_changes_of_a_biome_are_kept_while_another_is_looked_at() -> void:
	await _stage.pick(&"dusk")
	_details.colour_changed.emit(Stage.FLAG, Color("#AABBCC"))

	await _stage.pick(&"moon")
	assert_bool(_stage.shows("Save")).is_false()
	await _stage.pick(&"dusk")

	assert_that(_stage.status.drafts[&"dusk"].palette.flag_color).is_equal(Color("#AABBCC"))
	assert_bool(_stage.shows("Save")).is_true()
	assert_str(_stage.item(&"dusk").note).is_equal(LevelEditorBiomeBrowserItem.NOTE_NOT_SAVED)


func test_the_changes_of_the_level_s_biome_are_said_as_they_are_made() -> void:
	await _stage.pick(&"moon")
	_stage.level_biomes.clear()

	_details.setting_changed.emit(&"fog", &"strength", 0.3)

	assert_int(_stage.level_biomes.size()).is_equal(1)
	assert_float(_stage.level_biomes[0].fog.strength).is_equal(0.3)
	assert_object(_stage.level_biomes[0]).is_same(_stage.status.drafts[&"moon"])

	_details.setting_changed.emit(&"fog", &"strength", 0.5)

	# The same biome, changed in place: whoever shows it already shows the change.
	assert_int(_stage.level_biomes.size()).is_equal(1)
	assert_float(_stage.level_biomes[0].fog.strength).is_equal(0.5)


func test_the_changes_of_another_biome_are_not_the_level_s() -> void:
	await _stage.pick(&"dusk")
	_stage.level_biomes.clear()

	_details.setting_changed.emit(&"fog", &"strength", 0.3)

	assert_array(_stage.level_biomes).is_empty()


func test_saving_writes_the_changes_and_drops_the_draft() -> void:
	await _stage.pick(&"dusk")
	_details.colour_changed.emit(Stage.FLAG, Color("#AABBCC"))
	_details.sky_kind_picked.emit(SkyShapeConfig.Kind.RAYS)
	_stage.panel.get_browser().picked_name_typed.emit(&"dusk", "Dusk two")
	await _stage.settle()

	await _stage.press("Save")

	var kept: BiomeConfig = _stage.library.read(&"dusk").value
	assert_that(kept.palette.flag_color).is_equal(Color("#AABBCC"))
	assert_object(kept.sky_shape).is_instanceof(RaysSkyShapeConfig)
	assert_str(kept.resource_name).is_equal("Dusk two")
	assert_dict(_stage.status.drafts).is_empty()
	assert_bool(_stage.shows("Use")).is_true()
	assert_str(_stage.item(&"dusk").title).is_equal("Dusk two")


func test_a_biome_of_the_game_is_changed_and_saved_as_any_other() -> void:
	await _stage.pick(&"moon")
	_details.colour_changed.emit(Stage.FLAG, Color("#AABBCC"))
	await _stage.settle()

	await _stage.press("Save")

	var kept: BiomeConfig = _stage.library.read(&"moon").value
	assert_that(kept.palette.flag_color).is_equal(Color("#AABBCC"))
	assert_bool(_stage.library.is_saved(&"moon")).is_true()


func test_cancelling_gives_the_changes_up() -> void:
	await _stage.pick(&"dusk")
	_details.colour_changed.emit(Stage.FLAG, Color("#AABBCC"))
	await _stage.settle()

	await _stage.press("Cancel")

	assert_dict(_stage.status.drafts).is_empty()
	assert_that(_details.biome.palette.flag_color).is_equal(Stage.DUSK_FLAG)
	assert_bool(_stage.shows("Use")).is_true()


func test_a_new_biome_is_a_draft_like_the_level_s_until_it_is_saved() -> void:
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	await _stage.settle()

	var id: StringName = _stage.status.picked_id
	assert_str(id).is_equal("new_biome")
	assert_that(_stage.status.drafts[id].palette.flag_color).is_equal(Stage.MOON_FLAG)
	assert_str(_stage.status.drafts[id].resource_name).is_equal(LevelEditorBiomesPanel.NEW_NAME)
	assert_bool(_stage.library.is_saved(id)).is_false()

	await _stage.press("Save")

	assert_bool(_stage.library.is_saved(id)).is_true()
	assert_dict(_stage.status.drafts).is_empty()


func test_a_copy_is_a_draft_of_the_biome_as_it_shows() -> void:
	_stage.panel.get_browser().item_copy_requested.emit(&"dusk")

	var id: StringName = _stage.status.picked_id
	assert_str(id).is_equal("dusk_copy")
	assert_that(_stage.status.drafts[id].palette.flag_color).is_equal(Stage.DUSK_FLAG)


func test_a_new_biome_cancelled_is_gone() -> void:
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	await _stage.settle()

	await _stage.press("Cancel")

	assert_array(_stage.ids()).is_equal([&"dusk", &"moon"])
	assert_str(_stage.status.picked_id).is_empty()
