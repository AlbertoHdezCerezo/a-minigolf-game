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
	_button("BottomLeft/Grid").button_pressed = false
	_button("BottomLeft/View/ZoomRow/ZoomIn").pressed.emit()
	_button("BottomLeft/View/ZoomRow/ZoomOut").pressed.emit()

	assert_array(_asked).is_equal(["undo", "redo", "grid false", "zoom 1.15", "zoom 0.87"])


func test_the_phone_toggle_hides_the_phone_frame() -> void:
	_button("BottomLeft/View/Phone").button_pressed = false

	assert_bool(_hud.phone_frame.visible).is_false()


func test_undo_and_redo_show_what_they_would_do_and_whether_the_level_is_saved() -> void:
	var level := LevelData.new()
	var history := LevelEditHistory.new()

	_hud.show_history(history, "first-tiles.json")
	assert_bool(_button("TopRight/Undo").disabled).is_true()
	assert_str(_status()).is_equal("Saved · first-tiles.json")
	assert_bool(_unsaved_dot().visible).is_false()

	var edit := LevelEdit.new(level, "Place tiles")
	edit.set_tile(0, Vector2i.ZERO, LevelTile.new(&"floor"))
	history.push(edit)
	_hud.show_history(history)

	assert_bool(_button("TopRight/Undo").disabled).is_false()
	assert_bool(_button("TopRight/Redo").disabled).is_true()
	assert_str(_button("TopRight/Undo").tooltip_text).is_equal("Undo: place tiles (Ctrl + Z)")
	assert_str(_status()).is_equal("Unsaved changes")
	assert_bool(_unsaved_dot().visible).is_true()


func test_the_zoom_slider_follows_the_view_without_asking_again() -> void:
	_hud.show_zoom(2.0)

	var slider: HSlider = _hud.get_node("BottomLeft/View/ZoomRow/Zoom")
	assert_float(slider.value).is_equal(2.0)
	assert_array(_asked).is_empty()


func test_the_ink_is_dark_over_a_light_sky_and_white_over_a_dark_one() -> void:
	_hud.show_over(Color("#F6E7C8"))
	assert_bool(_hud.ink.is_equal_approx(LevelEditorLook.DARK_INK)).is_true()
	assert_bool(_hud.surface.is_equal_approx(Color("#F6E7C8"))).is_true()
	assert_bool(LevelEditorLook.ink_of(_hud).is_equal_approx(LevelEditorLook.DARK_INK)).is_true()

	_hud.show_over(Color("#42405A"))
	assert_bool(_hud.ink.is_equal_approx(LevelEditorLook.INK)).is_true()
	assert_bool(_hud.phone_frame.ink.is_equal_approx(LevelEditorLook.INK)).is_true()


func test_a_play_test_puts_the_controls_away_but_for_the_phone_and_the_way_back() -> void:
	_button("BottomLeft/View/Phone").button_pressed = false
	_hud.show_name("First tiles")

	_hud.show_playing(true, Color.NAVY_BLUE)

	assert_bool(_hud.phone_frame.visible).is_true()
	assert_bool(_hud.phone_frame.is_playing).is_true()
	assert_bool(_hud.phone_frame.shade.is_equal_approx(Color.NAVY_BLUE)).is_true()
	assert_bool(_button("Back").visible).is_true()
	assert_str(_button("Back").key_hint).is_equal("Esc")
	assert_str((_hud.get_node("Playing/Name") as Label).text).is_equal("Playing · First tiles")
	assert_bool((_hud.get_node("PlayNote") as Control).visible).is_true()
	assert_bool((_hud.get_node("TopRight") as Control).visible).is_false()
	assert_bool((_hud.get_node("BottomLeft") as Control).visible).is_false()
	_button("Back").pressed.emit()
	assert_array(_asked).is_equal(["close"])

	_hud.show_playing(false)

	assert_bool(_hud.phone_frame.visible).is_false()
	assert_bool(_button("Back").visible).is_false()
	assert_bool((_hud.get_node("Playing") as Control).visible).is_false()
	assert_bool((_hud.get_node("TopRight") as Control).visible).is_true()


func test_save_play_levels_and_the_name_ask_for_their_change() -> void:
	var asked: Array[String] = []
	_hud.save_requested.connect(func() -> void: asked.append("save"))
	_hud.play_requested.connect(func() -> void: asked.append("play"))
	_hud.levels_requested.connect(func() -> void: asked.append("levels"))
	_hud.name_changed.connect(func(text: String) -> void: asked.append("name %s" % text))
	var field: LineEdit = _hud.get_node("Top/Name")

	_button("TopRight/Save").pressed.emit()
	_button("TopRight/Play").pressed.emit()
	_button("Top/Levels").pressed.emit()
	field.text_submitted.emit("  Second hole ")

	assert_array(asked).is_equal(["save", "play", "levels", "name Second hole"])
	_hud.show_name("First tiles")
	assert_str(field.text).is_equal("First tiles")


func test_the_name_has_a_line_of_the_designs_width_and_no_pencil_while_it_is_typed() -> void:
	var field: LineEdit = _hud.get_node("Top/Name")

	field.grab_focus()

	assert_float(field.custom_minimum_size.x).is_equal(LevelEditorHud.NAME_EDIT_WIDTH)
	assert_bool(_button("Top/Rename").visible).is_false()

	field.release_focus()

	assert_bool(_button("Top/Rename").visible).is_true()


func test_escape_in_the_name_puts_the_old_name_back() -> void:
	var names: Array[String] = []
	_hud.name_changed.connect(func(text: String) -> void: names.append(text))
	var field: LineEdit = _hud.get_node("Top/Name")
	_hud.show_name("First tiles")
	field.grab_focus()
	field.text = "Half"
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true

	field.gui_input.emit(escape)

	assert_bool(field.has_focus()).is_false()
	assert_str(field.text).is_equal("First tiles")
	assert_array(names).is_equal(["First tiles"])

	field.grab_focus()
	field.text = "Second hole"
	field.text_submitted.emit(field.text)

	assert_array(names).is_equal(["First tiles", "Second hole"])


func test_the_issues_are_listed_under_a_count_and_a_click_picks_one() -> void:
	var picked: Array[int] = []
	_hud.issue_picked.connect(func(index: int) -> void: picked.append(index))

	_hud.show_history(LevelEditHistory.new(), "first-tiles.json")
	_hud.show_issues(["The level has no tee.", "The level has no cup."], 1)

	assert_int(_hud.get_node("Issues").get_child_count()).is_equal(3)
	assert_str(_button("Issues/Issue0").text).is_equal("The level has no tee.")
	assert_bool(_button("Issues/Issue0").dot.is_equal_approx(LevelEditorLook.REMOVE)).is_true()
	assert_bool(_button("Issues/Issue1").button_pressed).is_true()
	assert_str(_status()).is_equal("Saved, not playable yet")
	_button("Issues/Issue0").pressed.emit()
	assert_array(picked).is_equal([0])

	_hud.show_issues([])
	await get_tree().process_frame
	assert_int(_hud.get_node("Issues").get_child_count()).is_equal(0)


func test_a_save_that_failed_says_so() -> void:
	_hud.show_save_failed("the name is taken")

	assert_str(_status()).is_equal("Not saved: the name is taken")
	# The issues are listed after every save: they leave the reason where it is.
	_hud.show_issues(["The level has no tee."])
	assert_str(_status()).is_equal("Not saved: the name is taken")

	_hud.show_history(LevelEditHistory.new(), "first-tiles.json")

	assert_str(_status()).is_equal("Saved, not playable yet")


func test_a_level_in_no_file_is_not_called_saved() -> void:
	_hud.show_history(LevelEditHistory.new())

	assert_str(_status()).is_equal("Not saved yet")


func test_the_biome_picker_asks_through_the_hud() -> void:
	var asked: Array[String] = []
	_hud.biome_picked.connect(func(index: int) -> void: asked.append("pick %d" % index))
	_hud.biome_new_requested.connect(func() -> void: asked.append("new"))
	_hud.biome_edit_requested.connect(func() -> void: asked.append("edit"))

	_hud.show_biomes(["Dusk garden", "Mine"], 1, true)
	_hud.biome_picker.biome_picked.emit(0)
	_hud.biome_picker.new_requested.emit()
	_hud.biome_picker.edit_requested.emit()

	assert_array(asked).is_equal(["pick 0", "new", "edit"])
	assert_object(_hud.biome_picker.get_node_or_null("Edit")).is_not_null()


func test_changing_a_biome_puts_the_layers_and_the_tools_away() -> void:
	_hud.show_biomes(["Dusk garden", "Mine"], 1, true)

	_hud.show_changing_biome(true)

	assert_bool(_hud.layer_stack.visible).is_false()
	assert_bool((_hud.get_node("Tools") as Control).visible).is_false()
	assert_bool(_hud.biome_editor_slot.visible).is_true()

	_hud.show_changing_biome(false)

	assert_bool(_hud.layer_stack.visible).is_true()
	assert_bool(_hud.biome_editor_slot.visible).is_false()


func test_the_tools_are_a_column_of_round_buttons_with_the_picked_one_down() -> void:
	var picked: Array[int] = []
	_hud.tool_picked.connect(func(index: int) -> void: picked.append(index))

	_show_two_tools(1, false, ["Drag an area", "Place a tile"])

	assert_bool(_button("Tools/Area").is_round()).is_true()
	assert_object(_button("Tools/Area").icon).is_same(
		LevelEditorIcons.texture(LevelEditorIcons.AREA)
	)
	assert_str(_button("Tools/Area").tooltip_text).is_equal("Drag an area")
	assert_bool(_button("Tools/Area").button_pressed).is_false()
	assert_bool(_button("Tools/Pencil").button_pressed).is_true()
	_button("Tools/Area").pressed.emit()
	assert_array(picked).is_equal([0])
	_hud.show_picked_tool(0)
	assert_bool(_button("Tools/Area").button_pressed).is_true()
	assert_bool(_button("Tools/Pencil").button_pressed).is_false()


func test_the_options_stand_to_the_left_of_the_picked_tool() -> void:
	_hud.size = Vector2(1280.0, 800.0)
	_show_two_tools(1)
	_hud.options.add_child(LevelEditorWidgets.pill("Draw"))
	await get_tree().process_frame
	await get_tree().process_frame

	var tools: Control = _hud.get_node("Tools")
	var picked: Control = _button("Tools/Pencil")
	assert_float(_hud.options.position.x + _hud.options.size.x).is_equal_approx(
		tools.position.x - LevelEditorHud.OPTIONS_GAP, 1.0
	)
	assert_float(_hud.options.position.y).is_equal_approx(
		tools.position.y + picked.position.y + LevelEditorHud.OPTIONS_DROP, 1.0
	)

	_hud.clear_options()
	assert_int(_hud.options.get_child_count()).is_equal(0)


func test_a_tools_own_controls_float_over_the_level_until_others_take_their_place() -> void:
	var first := Button.new()
	var second := Button.new()
	assert_int(_hud.floating.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)

	_hud.show_floating(first)
	assert_object(first.get_parent()).is_same(_hud.floating)
	_hud.show_floating(second)

	assert_bool(first.is_queued_for_deletion()).is_true()
	assert_array(_hud.floating.get_children()).is_equal([second])
	_hud.show_floating(null)
	assert_int(_hud.floating.get_child_count()).is_equal(0)


func test_a_whole_picker_stands_further_from_the_tools_than_a_few_options() -> void:
	var option := Control.new()
	option.custom_minimum_size = Vector2(40.0, 20.0)
	_hud.options.add_child(option)

	_show_two_tools(1)
	await get_tree().process_frame
	var beside: float = _hud.options.position.x + _hud.options.size.x

	_hud.show_picked_tool(1, true)
	await get_tree().process_frame
	var as_picker: float = _hud.options.position.x + _hud.options.size.x

	assert_float(beside - as_picker).is_equal_approx(
		LevelEditorHud.PICKER_GAP - LevelEditorHud.OPTIONS_GAP, 0.01
	)
	assert_float(_hud.options.position.y + _hud.options.size.y * 0.5).is_equal_approx(
		_hud.size.y * 0.5, 1.0
	)


## Shows the Area and the Pencil tools, with the one at [param picked] picked.
func _show_two_tools(
	picked: int, are_options_centred: bool = false, hints: PackedStringArray = ["", ""]
) -> void:
	_hud.show_tools(["Area", "Pencil"], [LevelEditorIcons.AREA, LevelEditorIcons.PENCIL], hints)
	_hud.show_picked_tool(picked, are_options_centred)


func _button(path: String) -> LevelEditorButton:
	return _hud.get_node(path)


func _unsaved_dot() -> Control:
	return _hud.get_node("TopRight/Save/Unsaved")


func _status() -> String:
	return (_hud.get_node("TopRight/Status") as Label).text
