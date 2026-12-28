extends GdUnitTestSuite
## The preview of the level editor's HUD: it fills the HUD with a level's worth of
## things to look at, under the tabs of a few levels it opens and closes as asked, and
## reads the keys of the draw tile tool as the editor will. ARC-21.

const PREVIEW: PackedScene = preload(
	"res://scenes/debug/level_editor_hud_preview/level_editor_hud_preview.tscn"
)

var _tabs: LevelEditorTabs
var _strip: UiTabStrip
var _hud: LevelEditorHud
var _tiles: LevelEditorTilesPanel


func before_test() -> void:
	var preview: Control = auto_free(PREVIEW.instantiate())
	add_child(preview)
	_tabs = preview.get_node("%Tabs")
	_strip = _tabs.get_node("%Strip")
	_hud = _tabs.get_hud()
	_tiles = _hud.get_tools().get_options().get_child(0)
	await get_tree().process_frame


func _press(keycode: Key, is_pressed: bool = true) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = is_pressed
	get_viewport().push_input(key)


func test_it_shows_a_name_three_layers_and_five_tools() -> void:
	assert_str(_hud.get_level_name().level_name).is_equal("First tiles")
	assert_str(_hud.get_layers().get_row(2).title).is_equal("0")
	assert_int(_hud.get_tools().icons.size()).is_equal(5)


func test_it_shows_the_sky_of_the_biome_the_hud_says_the_level_has() -> void:
	var biome: Biome = _tabs.get_parent().get_node("%Biome")

	assert_object(biome.config).is_same(_hud.get_biomes_panel().get_level_biome())
	assert_object(biome.config).is_not_null()


func test_its_tools_are_named_by_the_tip() -> void:
	var choice: UiChoice = _hud.get_tools().get_node("%Choice")

	assert_bool(choice.get_button(0).hovered.get_connections().is_empty()).is_false()


func test_a_layer_asked_for_is_added_and_one_named_keeps_its_name() -> void:
	_hud.get_layers().layer_add_requested.emit(true)
	_hud.get_layers().layer_name_typed.emit(0, "Roof")

	assert_str(_hud.get_layers().get_row(0).title).is_equal("Roof")
	assert_str(_hud.get_layers().get_row(3).title).is_equal("0")


func test_while_it_is_shown_the_window_does_not_stretch_its_picture() -> void:
	assert_int(get_window().content_scale_mode).is_equal(Window.CONTENT_SCALE_MODE_DISABLED)
	assert_float(fmod(get_window().content_scale_factor, 1.0)).is_equal(0.0)


func test_only_the_options_of_the_picked_tool_show() -> void:
	var options: Control = _hud.get_tools().get_options()

	_hud.get_tools().picked.emit(3)

	for index: int in options.get_child_count():
		assert_bool((options.get_child(index) as Control).visible).is_equal(index == 3)
	assert_object(options.get_child(3)).is_instanceof(LevelEditorMoveOptions)


func test_it_opens_three_levels_one_of_them_not_saved_and_shows_the_first() -> void:
	assert_int(_strip.get_tab_count()).is_equal(3)
	assert_bool(_strip.get_tab(0).is_picked).is_true()
	assert_bool(_strip.get_tab(1).has_dot).is_true()


func test_a_new_level_asked_for_is_opened_with_its_name_ready_to_type() -> void:
	_tabs.new_requested.emit()

	assert_int(_strip.get_tab_count()).is_equal(4)
	assert_bool(_strip.get_tab(3).is_picked).is_true()
	assert_bool(_hud.get_level_name().is_renaming()).is_true()


func test_a_level_asked_to_close_is_closed() -> void:
	_tabs.close_requested.emit(_tabs.get_shown(), false)

	assert_int(_strip.get_tab_count()).is_equal(2)
	assert_str(_strip.get_tab(0).title).is_equal("Tower stair")


func test_closing_the_last_level_opens_a_new_one() -> void:
	for count: int in 3:
		_tabs.close_requested.emit(_tabs.get_shown(), false)

	assert_int(_strip.get_tab_count()).is_equal(1)
	assert_str(_strip.get_tab(0).title).is_equal("Untitled level")


func test_a_name_typed_shows_on_the_tab_as_not_saved_until_it_is_saved() -> void:
	_hud.get_level_name().name_typed.emit("Second tiles")

	assert_str(_strip.get_tab(0).title).is_equal("Second tiles")
	assert_bool(_strip.get_tab(0).has_dot).is_true()
	_hud.save_requested.emit()

	assert_bool(_strip.get_tab(0).has_dot).is_false()


func test_the_draw_tile_tool_shows_the_picked_tile_and_t_opens_and_shuts_the_tiles() -> void:
	assert_bool(_tiles.get_picked().is_visible_in_tree()).is_true()

	_press(KEY_T)
	assert_bool(_tiles.get_browser().is_visible_in_tree()).is_true()

	_press(KEY_T)
	assert_bool(_tiles.get_browser().is_visible_in_tree()).is_false()


func test_escape_shuts_the_tiles() -> void:
	_press(KEY_T)

	_press(KEY_ESCAPE)

	assert_bool(_tiles.status.is_open).is_false()


func test_r_turns_the_picked_tile_a_quarter_and_lights_its_key_while_held() -> void:
	_press(KEY_R)

	assert_int(_tiles.status.quarter_turns).is_equal(1)
	assert_array(_tiles.held_actions).is_equal([&"turn"])

	_press(KEY_R, false)
	assert_array(_tiles.held_actions).is_empty()


func test_a_key_let_go_after_another_tool_is_picked_is_no_longer_lit() -> void:
	_press(KEY_SHIFT)
	_hud.get_tools().picked.emit(1)

	_press(KEY_SHIFT, false)

	assert_bool(_tiles.visible).is_false()
	assert_array(_tiles.held_actions).is_empty()
