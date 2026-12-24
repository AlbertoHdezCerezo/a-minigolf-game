extends GdUnitTestSuite
## The preview of the level editor's HUD: it fills the HUD with a level's worth of
## things to look at. ARC-21.

const PREVIEW: PackedScene = preload(
	"res://scenes/debug/level_editor_hud_preview/level_editor_hud_preview.tscn"
)

var _hud: LevelEditorHud


func before_test() -> void:
	var preview: Control = auto_free(PREVIEW.instantiate())
	add_child(preview)
	_hud = preview.get_node("%Hud")
	await get_tree().process_frame


func test_it_shows_a_name_three_layers_and_five_tools() -> void:
	assert_str(_hud.get_level_name().level_name).is_equal("First tiles")
	assert_str(_hud.get_layers().get_row(2).title).is_equal("0")
	assert_int(_hud.get_tools().icons.size()).is_equal(5)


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
