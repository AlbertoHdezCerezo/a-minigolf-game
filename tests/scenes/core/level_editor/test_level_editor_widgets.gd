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


func test_a_choice_is_a_named_toggle_of_its_group() -> void:
	var group := ButtonGroup.new()
	var solid: LevelEditorButton = auto_free(
		LevelEditorWidgets.choice(group, "Solid", "", LevelEditorIcons.SOLID_GROUND, true)
	)
	var none: LevelEditorButton = auto_free(
		LevelEditorWidgets.choice(group, "None", "", LevelEditorIcons.NO_GROUND, false)
	)

	assert_str(solid.name).is_equal("Solid")
	assert_bool(solid.button_pressed).is_true()
	none.button_pressed = true
	assert_bool(solid.button_pressed).is_false()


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
	assert_vector(button.get_combined_minimum_size()).is_equal(Vector2(20.0, 28.0))
	assert_float(button.icon_size).is_equal(16.0)


func test_a_note_is_a_label_of_the_note_kind() -> void:
	var note: Label = auto_free(LevelEditorWidgets.note("Saved"))

	assert_str(note.text).is_equal("Saved")
	assert_str(String(note.theme_type_variation)).is_equal(String(LevelEditorLook.NOTE_LABEL))


func test_a_slider_is_as_wide_as_asked_and_takes_no_focus() -> void:
	var slider: HSlider = auto_free(LevelEditorWidgets.slider(72.0))

	assert_float(slider.custom_minimum_size.x).is_equal(72.0)
	assert_int(slider.focus_mode).is_equal(Control.FOCUS_NONE)


func test_the_wheel_over_a_slider_leaves_it_as_it_is() -> void:
	var slider: HSlider = auto_free(LevelEditorWidgets.slider())
	add_child(slider)
	slider.value = 40.0
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = slider.get_global_rect().get_center()
	wheel.global_position = wheel.position

	get_viewport().push_input(wheel, true)

	assert_float(slider.value).is_equal(40.0)


func test_clearing_a_host_leaves_it_empty() -> void:
	var host: BoxContainer = auto_free(LevelEditorWidgets.box(true))
	host.add_child(LevelEditorWidgets.label("One"))
	host.add_child(LevelEditorWidgets.label("Two"))

	LevelEditorWidgets.clear(host)

	assert_int(host.get_child_count()).is_equal(0)


func test_a_frame_is_a_pill_that_holds_controls() -> void:
	var frame: PanelContainer = auto_free(LevelEditorWidgets.frame())

	assert_float(frame.custom_minimum_size.y).is_equal(LevelEditorWidgets.HEIGHT)
	assert_bool(frame.draw.is_connected(LevelEditorWidgets.outline.bind(frame))).is_true()


func test_a_picture_shows_an_icon_without_taking_the_mouse() -> void:
	var picture: TextureRect = auto_free(LevelEditorWidgets.picture(LevelEditorIcons.WARNING, 13.0))

	assert_object(picture.texture).is_same(LevelEditorIcons.texture(LevelEditorIcons.WARNING))
	assert_vector(picture.custom_minimum_size).is_equal(Vector2(13.0, 13.0))
	assert_int(picture.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_a_scroll_area_scrolls_one_way_with_a_bar_as_thick_as_the_look_says() -> void:
	var area: ScrollContainer = auto_free(LevelEditorWidgets.scroll_area())
	var sideways: ScrollContainer = auto_free(LevelEditorWidgets.scroll_area(true))
	add_child(area)
	add_child(sideways)

	assert_int(area.vertical_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_SHOW_ALWAYS)
	assert_int(area.horizontal_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_DISABLED)
	assert_int(sideways.horizontal_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_SHOW_ALWAYS)
	assert_int(sideways.vertical_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_DISABLED)
	assert_vector(area.get_v_scroll_bar().get_combined_minimum_size()).is_equal(
		Vector2(LevelEditorLook.SCROLLBAR_WIDTH, 0.0)
	)
	assert_vector(sideways.get_h_scroll_bar().get_combined_minimum_size()).is_equal(
		Vector2(0.0, LevelEditorLook.SCROLLBAR_WIDTH)
	)


func test_the_grabber_of_a_scroll_area_shows_only_while_there_is_something_to_scroll() -> void:
	var area: ScrollContainer = auto_free(LevelEditorWidgets.scroll_area())
	area.theme = LevelEditorLook.theme(LevelEditorLook.DARK_INK, Color.WHITE)
	add_child(area)
	var bar: ScrollBar = area.get_v_scroll_bar()
	var grabber: StyleBoxFlat = bar.get_theme_stylebox(&"grabber")
	assert_float(grabber.bg_color.a).is_equal(0.0)

	bar.max_value = 200.0
	bar.page = 50.0

	assert_object(bar.get_theme_stylebox(&"grabber_pressed")).is_same(grabber)
	assert_that(grabber.bg_color).is_equal(LevelEditorLook.DARK_INK)

	area.theme = LevelEditorLook.theme(LevelEditorLook.INK, Color.BLACK)

	assert_that(grabber.bg_color).is_equal(LevelEditorLook.INK)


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
