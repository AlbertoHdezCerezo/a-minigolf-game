extends GdUnitTestSuite
## LevelEditorWidgets: the controls it makes are what they say, with their hint, and take
## no keyboard focus from the editor's shortcuts.


func test_a_pill_is_a_button_with_its_text_and_hint() -> void:
	var pill: Button = auto_free(LevelEditorWidgets.pill("Save", "Save the level"))

	assert_str(pill.text).is_equal("Save")
	assert_str(pill.tooltip_text).is_equal("Save the level")
	assert_int(pill.focus_mode).is_equal(Control.FOCUS_NONE)
	assert_bool(pill.toggle_mode).is_false()


func test_a_toggle_stays_down() -> void:
	var toggle: Button = auto_free(LevelEditorWidgets.toggle("Grid"))

	assert_bool(toggle.toggle_mode).is_true()


func test_a_small_pill_is_lower() -> void:
	var small: Button = auto_free(LevelEditorWidgets.pill("x", "", true))

	assert_float(small.custom_minimum_size.y).is_equal(LevelEditorWidgets.SMALL_HEIGHT)


func test_a_box_lays_its_controls_out_without_taking_the_mouse() -> void:
	var column: BoxContainer = auto_free(LevelEditorWidgets.box(true))
	var row: BoxContainer = auto_free(LevelEditorWidgets.box(false))

	assert_bool(column is VBoxContainer).is_true()
	assert_bool(row is HBoxContainer).is_true()
	assert_int(column.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
