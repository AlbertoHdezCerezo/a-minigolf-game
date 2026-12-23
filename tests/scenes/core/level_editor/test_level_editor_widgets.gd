extends GdUnitTestSuite
## LevelEditorWidgets: the controls it makes are what they say, with their hint, and take
## no keyboard focus from the editor's shortcuts.


func test_a_pill_is_a_button_with_its_text_its_icon_and_its_hint() -> void:
	var pill: LevelEditorButton = auto_free(
		LevelEditorWidgets.pill("Save", "Save the level", LevelEditorIcons.SAVE)
	)

	assert_str(pill.text).is_equal("Save")
	assert_str(pill.tooltip_text).is_equal("Save the level")
	assert_object(pill.icon).is_same(LevelEditorIcons.texture(LevelEditorIcons.SAVE))
	assert_int(pill.focus_mode).is_equal(Control.FOCUS_NONE)
	assert_bool(pill.toggle_mode).is_false()
	assert_float(pill.height).is_equal(LevelEditorWidgets.HEIGHT)


func test_a_toggle_stays_down() -> void:
	var toggle: LevelEditorButton = auto_free(LevelEditorWidgets.toggle("Grid"))

	assert_bool(toggle.toggle_mode).is_true()


func test_a_small_pill_is_lower() -> void:
	var small: LevelEditorButton = auto_free(LevelEditorWidgets.pill("x", "", &"", true))

	assert_float(small.height).is_equal(LevelEditorWidgets.SMALL_HEIGHT)


func test_a_key_pill_tells_a_key_and_is_not_clicked() -> void:
	var pill: LevelEditorButton = auto_free(LevelEditorWidgets.key_pill("Remove", "Shift"))

	assert_str(pill.key_hint).is_equal("Shift")
	assert_int(pill.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_a_small_key_pill_is_lower_with_smaller_words() -> void:
	var pill: LevelEditorButton = auto_free(LevelEditorWidgets.key_pill("Back", "Esc", true))

	assert_float(pill.height).is_equal(LevelEditorWidgets.KEY_HEIGHT)
	assert_int(pill.font_size).is_equal(LevelEditorLook.NOTE_SIZE)


func test_a_step_is_a_number_in_a_circle_and_what_to_do() -> void:
	var step: BoxContainer = auto_free(LevelEditorWidgets.step(1, "Drag from a tile"))

	assert_str((step.get_node("Words") as Label).text).is_equal("Drag from a tile")
	assert_vector((step.get_node("Number") as Control).custom_minimum_size).is_equal(
		Vector2.ONE * LevelEditorWidgets.STEP_SIZE
	)


func test_a_round_button_is_as_wide_as_it_is_high() -> void:
	var button: LevelEditorButton = auto_free(
		LevelEditorWidgets.round_button(LevelEditorIcons.PLAY, "Play", 36.0)
	)

	assert_bool(button.is_round()).is_true()
	assert_vector(button.get_combined_minimum_size()).is_equal(Vector2(36.0, 36.0))


func test_a_bare_button_has_no_outline_and_the_size_it_is_given() -> void:
	var button: LevelEditorButton = auto_free(
		LevelEditorWidgets.bare(LevelEditorIcons.ZOOM_IN, "Zoom in", Vector2(20.0, 28.0), 16.0)
	)

	assert_int(button.look).is_equal(LevelEditorButton.Look.BARE)
	assert_vector(button.get_combined_minimum_size()).is_equal(Vector2(28.0, 28.0))
	assert_float(button.icon_size).is_equal(16.0)


func test_a_note_is_a_label_of_the_note_kind() -> void:
	var note: Label = auto_free(LevelEditorWidgets.note("Saved"))

	assert_str(note.text).is_equal("Saved")
	assert_str(String(note.theme_type_variation)).is_equal(String(LevelEditorLook.NOTE_LABEL))


func test_a_slider_is_as_wide_as_asked_and_takes_no_focus() -> void:
	var slider: HSlider = auto_free(LevelEditorWidgets.slider(72.0))

	assert_float(slider.custom_minimum_size.x).is_equal(72.0)
	assert_int(slider.focus_mode).is_equal(Control.FOCUS_NONE)


func test_a_frame_is_a_pill_that_holds_controls() -> void:
	var frame: PanelContainer = auto_free(LevelEditorWidgets.frame())

	assert_float(frame.custom_minimum_size.y).is_equal(LevelEditorWidgets.HEIGHT)
	assert_bool(frame.draw.is_connected(LevelEditorWidgets.outline.bind(frame))).is_true()


func test_a_picture_shows_an_icon_without_taking_the_mouse() -> void:
	var picture: TextureRect = auto_free(LevelEditorWidgets.picture(LevelEditorIcons.WARNING, 13.0))

	assert_object(picture.texture).is_same(LevelEditorIcons.texture(LevelEditorIcons.WARNING))
	assert_vector(picture.custom_minimum_size).is_equal(Vector2(13.0, 13.0))
	assert_int(picture.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_a_box_lays_its_controls_out_without_taking_the_mouse() -> void:
	var column: BoxContainer = auto_free(LevelEditorWidgets.box(true))
	var row: BoxContainer = auto_free(LevelEditorWidgets.box(false))

	assert_bool(column is VBoxContainer).is_true()
	assert_bool(row is HBoxContainer).is_true()
	assert_int(column.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_escape_leaves_a_field_and_goes_no_further() -> void:
	var field: LineEdit = auto_free(LevelEditorWidgets.field("Type here"))
	add_child(field)
	field.grab_focus()
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true

	get_viewport().push_input(escape, true)

	assert_str(field.placeholder_text).is_equal("Type here")
	assert_bool(field.has_focus()).is_false()
	assert_bool(get_viewport().is_input_handled()).is_true()
