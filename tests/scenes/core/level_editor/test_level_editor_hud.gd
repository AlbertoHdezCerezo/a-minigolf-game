extends GdUnitTestSuite
## LevelEditorHud: its controls ask for what they say, it shows what undo and redo would do
## and whether the level is saved, and it picks an ink that reads on the sky.

var _hud: LevelEditorHud
var _asked: Array[String]


func before_test() -> void:
	_hud = auto_free(LevelEditorHud.new())
	add_child(_hud)
	_asked = []
	_hud.undo_requested.connect(func() -> void: _asked.append("undo"))
	_hud.redo_requested.connect(func() -> void: _asked.append("redo"))
	_hud.close_requested.connect(func() -> void: _asked.append("close"))
	_hud.grid_toggled.connect(func(is_shown: bool) -> void: _asked.append("grid %s" % is_shown))
	_hud.zoom_changed.connect(func(zoom: float) -> void: _asked.append("zoom %.2f" % zoom))


func test_the_controls_ask_for_what_they_say() -> void:
	_button("TopRight/Undo").pressed.emit()
	_button("TopRight/Redo").pressed.emit()
	_button("TopRight/Close").pressed.emit()
	_button("BottomLeft/Grid").button_pressed = false
	_button("BottomLeft/ZoomIn").pressed.emit()
	_button("BottomLeft/ZoomOut").pressed.emit()

	assert_array(_asked).is_equal(["undo", "redo", "close", "grid false", "zoom 1.15", "zoom 0.87"])


func test_the_phone_toggle_hides_the_phone_frame() -> void:
	_button("BottomLeft/Phone").button_pressed = false

	assert_bool(_hud.phone_frame.visible).is_false()


func test_undo_and_redo_show_what_they_would_do_and_whether_the_level_is_saved() -> void:
	var level := LevelData.new()
	var history := LevelEditHistory.new()

	_hud.show_history(history)
	assert_bool(_button("TopRight/Undo").disabled).is_true()
	assert_str(_status()).is_empty()

	var edit := LevelEdit.new(level, "Place tiles")
	edit.set_tile(0, Vector2i.ZERO, LevelTile.new(&"floor"))
	history.push(edit)
	_hud.show_history(history)

	assert_bool(_button("TopRight/Undo").disabled).is_false()
	assert_bool(_button("TopRight/Redo").disabled).is_true()
	assert_str(_button("TopRight/Undo").tooltip_text).is_equal("Undo: place tiles (Ctrl+Z)")
	assert_str(_status()).is_equal("Not saved")


func test_the_zoom_slider_follows_the_view_without_asking_again() -> void:
	_hud.show_zoom(2.0)

	assert_float((_hud.get_node("BottomLeft/Zoom") as HSlider).value).is_equal(2.0)
	assert_array(_asked).is_empty()


func test_the_ink_is_dark_over_a_light_sky_and_white_over_a_dark_one() -> void:
	_hud.show_over(Color("#DCEBDD"))
	assert_bool(_hud.modulate.is_equal_approx(LevelEditorHud.DARK_INK)).is_true()

	_hud.show_over(Color("#42405A"))
	assert_bool(_hud.modulate.is_equal_approx(Color.WHITE)).is_true()


func test_the_controls_can_be_put_away_and_the_phone_frame_stays() -> void:
	_hud.set_controls_visible(false)

	assert_bool((_hud.get_node("TopRight") as Control).visible).is_false()
	assert_bool((_hud.get_node("BottomLeft") as Control).visible).is_false()
	assert_bool(_hud.phone_frame.visible).is_true()


func test_the_tools_are_a_column_of_buttons_with_the_picked_one_down() -> void:
	_hud.tool_picked.connect(func(index: int) -> void: _asked.append("tool %d" % index))

	_hud.show_tools(["Area", "Pencil"], ["Drag a rectangle", "Place a tile"], 1)
	_button("Right/Tools/Area").pressed.emit()

	assert_bool(_button("Right/Tools/Pencil").button_pressed).is_true()
	assert_bool(_button("Right/Tools/Area").button_pressed).is_false()
	assert_str(_button("Right/Tools/Area").tooltip_text).is_equal("Drag a rectangle")
	assert_array(_asked).is_equal(["tool 0"])


func test_the_options_of_a_tool_can_be_cleared_for_the_next() -> void:
	_hud.options.add_child(Button.new())

	_hud.clear_options()

	assert_int(_hud.options.get_child_count()).is_equal(0)


func _button(path: String) -> Button:
	return _hud.get_node(path)


func _status() -> String:
	return (_hud.get_node("TopRight/Status") as Label).text
