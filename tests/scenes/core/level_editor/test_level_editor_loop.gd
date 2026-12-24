extends GdUnitTestSuite
## LevelEditorLoop, as the real scene: it opens its level, the layer stack and the buttons
## change the level through edits that undo, the view's controls work, and it ends when the
## person leaves.

const EDITOR: PackedScene = preload("res://scenes/core/level_editor/level_editor_loop.tscn")
const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")
const SAVED: String = "user://test_level_editor_loop"

var _loop: LevelEditorLoop
var _outcomes: Array[StringName]


func before_test() -> void:
	_loop = auto_free(EDITOR.instantiate())
	# The test run keeps its window.
	_loop.window_size = Vector2i.ZERO
	_loop.documents.store = LevelStore.new(SAVED)
	_loop.biomes.library = BiomeLibrary.new([BiomeLibrary.SHIPPED_DIRECTORY, SAVED])
	# The pencil's favourites are the test's own too, never the person's.
	for tool: LevelEditorTool in _loop.tools:
		if tool is LevelEditorPencilTool:
			(tool as LevelEditorPencilTool).favourites = LevelEditorFavourites.new(
				SAVED + "/favourite_tiles.json"
			)
	add_child(_loop)
	_outcomes = []
	_loop.ended.connect(
		func(outcome: StringName, _data: Dictionary) -> void: _outcomes.append(outcome)
	)
	_loop.controller.enabled = true


func after_test() -> void:
	if DirAccess.dir_exists_absolute(SAVED):
		for file: String in DirAccess.get_files_at(SAVED):
			DirAccess.remove_absolute(SAVED.path_join(file))
		DirAccess.remove_absolute(SAVED)


func test_it_opens_its_level_file_the_persons_copy_of_it_or_the_level_given() -> void:
	_loop.start()

	assert_str(_loop.session.level.name).is_equal("First tiles")
	assert_int(_stack().get_child_count()).is_equal(_loop.session.level.layers.size() + 2)

	var level := LevelData.new()
	level.name = "Given"
	_loop.start({LevelEditorLoop.LEVEL: level})

	assert_object(_loop.session.level).is_same(level)

	_loop.documents.store.save(_named("First tiles"))
	_loop.start()

	assert_int(_loop.session.level.layers[0].tiles.size()).is_equal(1)
	assert_str(_loop.documents.path).is_equal(SAVED + "/first_tiles.json")


func test_the_layer_stack_changes_the_level_through_edits_that_undo() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_loop.session.level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))

	_stack().layer_added.emit(0)
	assert_int(_loop.session.level.layers.size()).is_equal(2)
	assert_int(_loop.session.active_layer).is_equal(0)
	assert_str(_loop.session.level.tile_at(1, Vector2i.ZERO).tile).is_equal("tee")

	_stack().layer_moved.emit(0, 1)
	assert_int(_loop.session.active_layer).is_equal(1)
	assert_str(_loop.session.level.tile_at(0, Vector2i.ZERO).tile).is_equal("tee")

	_stack().layer_removed.emit(1)
	assert_int(_loop.session.level.layers.size()).is_equal(1)

	_hud().undo_requested.emit()
	_hud().undo_requested.emit()
	_hud().undo_requested.emit()
	assert_int(_loop.session.level.layers.size()).is_equal(1)
	assert_str(_loop.session.level.tile_at(0, Vector2i.ZERO).tile).is_equal("tee")
	_hud().redo_requested.emit()
	assert_int(_loop.session.level.layers.size()).is_equal(2)


func test_a_drag_of_a_layer_over_several_rows_is_one_step_of_undo() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_loop.add_layer(1)
	_loop.add_layer(2)
	_loop.session.level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))
	_stack().start_drag(0, 300.0)

	_stack().drag_to(300.0 - LevelEditorLayerStack.ROW_HEIGHT * 2.4)

	assert_str(_loop.session.level.tile_at(2, Vector2i.ZERO).tile).is_equal("tee")
	assert_int(_loop.session.active_layer).is_equal(2)
	_stack().end_drag()
	_hud().undo_requested.emit()
	assert_str(_loop.session.level.tile_at(0, Vector2i.ZERO).tile).is_equal("tee")
	assert_int(_loop.session.level.layers.size()).is_equal(3)


func test_the_stack_picks_and_hides_layers() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_loop.add_layer(1)

	_stack().layer_picked.emit(0)
	_stack().layer_hidden_changed.emit(1, true)

	assert_int(_loop.session.active_layer).is_equal(0)
	assert_bool(_loop.session.is_layer_hidden(1)).is_true()
	assert_bool(_loop.session.history.can_undo()).is_true()


func test_the_keyboard_undoes_and_redoes_what_the_buttons_and_the_console_did() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_loop.add_layer(1)

	_key(KEY_Z, true, false)
	assert_int(_loop.session.level.layers.size()).is_equal(1)

	_key(KEY_Z, true, true)
	assert_int(_loop.session.level.layers.size()).is_equal(2)

	var console: LevelEditorConsole = _loop.get_node("%LevelEditorConsole")
	console.line_entered.emit("place tee 2 3")
	var layer: int = _loop.session.active_layer
	assert_str(_loop.session.level.tile_at(layer, Vector2i(2, 3)).tile).is_equal("tee")
	assert_str((console.get_node("Reply") as Label).text).is_equal("ok")
	console.line_entered.emit("save")
	assert_str(_loop.documents.path).is_equal(SAVED + "/untitled.json")

	_key(KEY_Z, true, false)
	assert_object(_loop.session.level.tile_at(layer, Vector2i(2, 3))).is_null()


func test_the_view_zooms_turns_and_shows_or_hides_its_grid() -> void:
	_loop.start()
	var view: LevelEditorView = _loop.get_node("%LevelEditorView")
	var yaw: float = view.yaw_degrees

	_hud().zoom_changed.emit(2.0)
	_hud().grid_toggled.emit(false)
	_key(KEY_RIGHT, false, false)

	assert_float(view.zoom).is_equal(2.0)
	assert_bool(view.is_grid_visible).is_false()
	assert_float(view.yaw_degrees).is_equal_approx(yaw + 45.0, 0.001)
	assert_float(_hud().phone_frame.phone.size.y).is_equal_approx(
		_hud().size.y * LevelEditorView.PHONE_HEIGHT_SHARE * 2.0, 0.01
	)


func test_a_drag_of_the_area_tool_places_tiles_where_the_pointer_goes() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})

	_pointer(Vector2i(0, 0), true)
	_pointer(Vector2i(2, 1))
	_release()

	assert_int(_loop.session.level.layers[0].tiles.size()).is_equal(6)
	assert_int(_loop.session.level.tile_at(0, Vector2i(2, 1)).walls).is_equal(
		GridSide.EAST | GridSide.SOUTH
	)
	assert_str(_loop.session.history.undo_label()).is_equal("Place area")
	assert_int(_hud().overlay.cursor.size()).is_equal(4)

	# An undo asked for while the next drag is open waits: the drag is kept whole.
	_pointer(Vector2i(0, 0), true, true)
	_pointer(Vector2i(1, 0), false, true)
	_key(KEY_Z, true, false)
	_release()

	assert_int(_loop.session.level.layers[0].tiles.size()).is_equal(4)
	_key(KEY_Z, true, false)
	_key(KEY_Z, true, false)
	assert_int(_loop.session.level.layers[0].tiles.size()).is_equal(0)
	assert_bool(_loop.session.history.can_undo()).is_false()

	# A press whose release never came is called off by the next press.
	_pointer(Vector2i(5, 5), true)
	_pointer(Vector2i(6, 5))
	_loop.controller.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_release()
	assert_int(_loop.session.level.layers[0].tiles.size()).is_equal(0)


func test_clicks_of_the_pencil_place_replace_and_remove_a_tile() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_hud().tool_picked.emit(1)
	var pencil: LevelEditorPencilTool = _loop.active_tool

	_pointer(Vector2i(1, 1), true)
	_release()
	pencil.pick(&"cup")
	_key(KEY_R, false, false)
	_pointer(Vector2i(1, 1), true)
	_release()

	(
		assert_bool(_loop.session.level.tile_at(0, Vector2i(1, 1)).equals(LevelTile.new(&"cup", 1)))
		. is_true()
	)
	_pointer(Vector2i(1, 1), true, true)
	_release()
	assert_object(_loop.session.level.tile_at(0, Vector2i(1, 1))).is_null()
	_hud().undo_requested.emit()
	_hud().undo_requested.emit()
	assert_str(_loop.session.level.tile_at(0, Vector2i(1, 1)).tile).is_equal("floor")


func test_the_cursor_is_the_edge_under_the_pointer_in_the_pencils_edges_mode() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_hud().tool_picked.emit(1)
	var pencil: LevelEditorPencilTool = _loop.active_tool
	assert_int(_hud().options.get_child_count()).is_greater(0)

	pencil.is_edge_mode = true
	_pointer(Vector2i(0, 0))

	assert_int(_hud().overlay.cursor.size()).is_equal(2)


func test_a_drag_of_the_move_tool_slides_the_level_and_marks_what_leaves_the_phone() -> void:
	var level := LevelData.new()
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	_loop.start({LevelEditorLoop.LEVEL: level})
	assert_int(Cursors.shown).is_equal(Input.CURSOR_CROSS)
	_hud().tool_picked.emit(3)
	assert_int(Cursors.shown).is_equal(Input.CURSOR_MOVE)
	await get_tree().process_frame
	assert_int(_hud().overlay.get_marks().size()).is_equal(0)

	_pointer(Vector2i(0, 0), true)
	_pointer(Vector2i(30, 0))
	_release()
	await get_tree().process_frame

	assert_str(level.tile_at(0, Vector2i(30, 0)).tile).is_equal("tee")
	assert_int(_hud().overlay.get_marks().size()).is_equal(2)
	assert_bool(_hud().overlay.are_marks_wrong()).is_true()
	assert_str(_hud().overlay.get_note()).is_equal("2 tiles are outside the phone")
	assert_int(_hud().overlay.get_note_place()).is_equal(LevelEditorOverlay.NotePlace.BAR)


func test_a_drag_of_the_ground_tool_leaves_the_ground_out_and_marks_the_cells() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_hud().tool_picked.emit(4)

	_pointer(Vector2i(0, 0), true)
	_pointer(Vector2i(1, 0))
	await get_tree().process_frame
	assert_int(_hud().overlay.get_selection().size()).is_equal(4)
	assert_str(_hud().overlay.get_selection_note()).is_equal("No ground 2 × 1")
	_release()
	await get_tree().process_frame

	assert_bool(_loop.session.level.has_ground(Vector2i(1, 0))).is_false()
	assert_int(_hud().overlay.get_marks().size()).is_equal(2)
	assert_bool(_hud().overlay.are_marks_wrong()).is_false()
	assert_str(_hud().overlay.get_note()).is_equal("No ground")
	assert_int(_hud().overlay.get_note_place()).is_equal(LevelEditorOverlay.NotePlace.CHIP)
	assert_int(_hud().overlay.get_selection().size()).is_equal(0)


func test_saving_writes_the_level_under_its_name_and_marks_it_saved() -> void:
	_loop.start()
	_hud().name_changed.emit("My first hole")
	assert_bool(_loop.session.history.is_saved()).is_false()

	_key(KEY_S, true, false)

	var file: LevelFile = LevelFile.read(SAVED + "/my_first_hole.json")
	assert_str(file.level.name).is_equal("My first hole")
	assert_bool(_loop.session.history.is_saved()).is_true()
	assert_int(_hud().get_node("Issues").get_child_count()).is_equal(0)
	_hud().undo_requested.emit()
	assert_str(_loop.session.level.name).is_equal("First tiles")


func test_a_level_saved_with_issues_lists_them_until_they_are_fixed() -> void:
	var level := LevelData.new()
	level.name = "Broken"
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(3, 0), LevelTile.new(&"floor"))
	_loop.start({LevelEditorLoop.LEVEL: level})

	_hud().save_requested.emit()

	assert_bool(FileAccess.file_exists(SAVED + "/broken.json")).is_true()
	assert_array(_issue_kinds()).is_equal([LevelIssue.NO_CUP, LevelIssue.CUT_OFF])
	assert_int(_shown_issues()).is_equal(2)

	_hud().issue_picked.emit(1)
	assert_int(_hud().overlay.get_marks().size()).is_equal(1)
	assert_bool(_hud().overlay.are_marks_wrong()).is_true()
	assert_str(_hud().overlay.get_note()).is_equal(_loop.issues[1].message)

	var edit: LevelEdit = _loop.session.begin("Fix")
	edit.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	edit.set_tile(0, Vector2i(2, 0), LevelTile.new(&"floor"))
	await get_tree().process_frame
	assert_array(_issue_kinds()).is_equal([LevelIssue.NO_CUP])
	assert_int(_hud().overlay.get_marks().size()).is_equal(0)

	edit.set_tile(0, Vector2i(3, 0), LevelTile.new(&"cup"))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_shown_issues()).is_equal(0)

	# Another level takes the name of the one in the file: the save is refused, and the
	# issues listed after it leave the reason to read.
	var twin := LevelData.new()
	twin.name = "Broken"
	twin.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))
	_loop.start({LevelEditorLoop.LEVEL: twin})

	assert_int(_loop.save()).is_not_equal(OK)

	assert_int(_shown_issues()).is_greater(0)
	assert_str((_hud().get_node("TopRight/Status") as Label).text).starts_with("Not saved: ")


func test_play_runs_a_level_that_can_be_played_in_the_phone_until_escape() -> void:
	var level := LevelData.new()
	level.name = "No cup"
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))
	_loop.start({LevelEditorLoop.LEVEL: level})

	_hud().play_requested.emit()

	assert_bool(_loop.is_playing()).is_false()
	assert_array(_issue_kinds()).is_equal([LevelIssue.NO_CUP])
	assert_int(_shown_issues()).is_equal(1)

	_loop.start()
	var view: LevelEditorView = _loop.get_node("%LevelEditorView")
	view.zoom = 2.0

	assert_float(Parameters.read(Parameters.SKY_ROUNDNESS)).is_equal(1.0)
	assert_int(Cursors.shown).is_equal(Input.CURSOR_CROSS)

	_key(KEY_ENTER, true, false)

	assert_bool(_loop.is_playing()).is_true()
	assert_float(Parameters.read(Parameters.SKY_ROUNDNESS)).is_equal(0.0)
	assert_int(Cursors.shown).is_equal(Input.CURSOR_ARROW)
	assert_bool(FileAccess.file_exists(SAVED + "/first_tiles.json")).is_true()
	assert_bool(view.visible).is_false()
	assert_bool((_hud().get_node("TopRight") as Control).visible).is_false()
	var play_test: LevelEditorPlayTest = _loop.get_node("%LevelEditorPlayTest")
	assert_float(play_test.size.y).is_equal_approx(
		_hud().size.y * LevelEditorView.PHONE_HEIGHT_SHARE, 1.0
	)
	assert_object(play_test.get_loop().get_node("%Level").get("course")).is_not_null()
	_pointer(Vector2i(9, 9), true)
	_release()
	assert_object(_loop.session.level.tile_at(0, Vector2i(9, 9))).is_null()
	# The keys are the game's too: the editor's shortcuts wait.
	var tiles: int = _loop.session.level.layers[0].tiles.size()
	var turned: float = view.yaw_degrees
	_key(KEY_Z, true, false)
	_key(KEY_LEFT, false, false)
	assert_int(_loop.session.level.layers[0].tiles.size()).is_equal(tiles)
	assert_float(view.yaw_degrees).is_equal(turned)
	assert_float(_hud().phone_frame.phone.size.y).is_equal_approx(play_test.size.y, 1.0)

	_key(KEY_ESCAPE, false, false)

	assert_bool(_loop.is_playing()).is_false()
	assert_float(Parameters.read(Parameters.SKY_ROUNDNESS)).is_equal(1.0)
	assert_int(Cursors.shown).is_equal(Input.CURSOR_CROSS)
	assert_bool(view.visible).is_true()
	assert_float(view.zoom).is_equal(2.0)
	assert_bool((_hud().get_node("TopRight") as Control).visible).is_true()
	assert_array(_outcomes).is_empty()


func test_a_new_biome_is_a_copy_the_level_shows_as_it_is_changed() -> void:
	_loop.start()
	var view: LevelEditorView = _loop.get_node("%LevelEditorView")
	var panel: LevelEditorBiomePanel = _loop.get_node("%LevelEditorBiomePanel")
	assert_str(_picked_biome()).is_equal("Rose terrace")

	_hud().biome_picked.emit(0)
	assert_str(_loop.session.level.biome).is_equal("coral_cliff")
	_hud().biome_new_requested.emit()

	assert_str(_loop.session.level.biome).is_equal("custom")
	assert_bool(panel.visible).is_true()
	assert_str(_picked_biome()).is_equal("Custom")
	assert_bool(_hud().layer_stack.visible).is_false()
	panel.pick_color(&"sky", "center_color")
	panel.set_picked_color(Color.BLACK)
	assert_that(_hud().ink).is_equal(LevelEditorLook.INK)
	panel.set_picked_color(Color.WHITE)
	assert_that(_hud().ink).is_equal(LevelEditorLook.DARK_INK)
	_key(KEY_ESCAPE, false, false)
	assert_bool(panel.visible).is_false()
	assert_array(_outcomes).is_empty()
	_hud().biome_edit_requested.emit()
	assert_bool(panel.visible).is_true()
	panel.pick_color(&"palette", "floor_top_color")
	panel.set_picked_color(Color.RED)
	assert_that(view.get_biome().palette.floor_top_color).is_equal(Color.RED)

	_key(KEY_Z, true, false)

	assert_str(_loop.session.level.biome).is_equal("coral_cliff")
	assert_bool(panel.visible).is_false()
	assert_that(_loop.biomes.library.read(&"custom").biome.palette.floor_top_color).is_equal(
		Color.RED
	)


func test_the_levels_window_opens_another_level_and_the_editor_stops_reading_keys() -> void:
	_loop.documents.store.save(_named("Bridge"))
	_loop.start()

	_key(KEY_O, true, false)
	assert_bool(_levels().visible).is_true()
	_key(KEY_ESCAPE, false, false)
	assert_bool(_levels().visible).is_false()
	assert_array(_outcomes).is_empty()

	_hud().levels_requested.emit()
	_key(KEY_Z, true, false)
	_levels().open_requested.emit(SAVED + "/bridge.json")

	assert_bool(_levels().visible).is_false()
	assert_str(_loop.session.level.name).is_equal("Bridge")
	assert_str((_hud().get_node("Top/Name") as LineEdit).text).is_equal("Bridge")
	_key(KEY_ESCAPE, false, false)
	assert_array(_outcomes).is_equal([LevelEditorLoop.CLOSED])


func test_escape_calls_off_a_drag_before_it_leaves_the_editor() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_pointer(Vector2i(0, 0), true)
	_pointer(Vector2i(2, 1))

	_key(KEY_ESCAPE, false, false)
	_release()

	assert_int(_loop.session.level.layers[0].tiles.size()).is_equal(0)
	assert_array(_outcomes).is_empty()
	assert_bool(_loop.session.history.can_undo()).is_false()


func test_leaving_ends_the_editor_after_asking_about_changes_not_saved() -> void:
	_loop.start()
	_loop.rename("Changed")

	_key(KEY_ESCAPE, false, false)
	assert_bool(_levels().is_asking()).is_true()
	assert_array(_outcomes).is_empty()
	# Esc again calls the question off, and the window with it: it was open only to ask.
	_key(KEY_ESCAPE, false, false)
	assert_bool(_levels().visible).is_false()
	assert_array(_outcomes).is_empty()
	_key(KEY_ESCAPE, false, false)
	_levels().unsaved_answered.emit(LevelEditorLevelsWindow.DISCARD)

	assert_array(_outcomes).is_equal([LevelEditorLoop.CLOSED])
	# The game has its pointer back.
	assert_int(Cursors.shown).is_equal(Input.CURSOR_ARROW)


## Moves the pointer to the middle of [param cell] of the active layer, pressing the left
## button there when [param is_press].
func _pointer(cell: Vector2i, is_press: bool = false, has_shift: bool = false) -> void:
	var view: LevelEditorView = _loop.get_node("%LevelEditorView")
	var at: Vector2 = view.screen_position(view.cell_position(cell, _loop.session.active_layer))
	var event: InputEventMouse
	if is_press:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = true
		event = button
	else:
		event = InputEventMouseMotion.new()
	event.position = at
	event.shift_pressed = has_shift
	# In the viewport's own space: the window of a test run is stretched.
	get_viewport().push_input(event, true)


func _release() -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = false
	get_viewport().push_input(button, true)


func _issue_kinds() -> Array[StringName]:
	var kinds: Array[StringName] = []
	for issue: LevelIssue in _loop.issues:
		kinds.append(issue.kind)
	return kinds


## How many issues the HUD lists.
func _shown_issues() -> int:
	var shown: int = 0
	for child: Node in _hud().get_node("Issues").get_children():
		if not child.is_queued_for_deletion() and String(child.name).begins_with("Issue"):
			shown += 1
	return shown


## The name of the biome the HUD shows as picked.
func _picked_biome() -> String:
	return _hud().biome_picker.get_node("Picked").get_meta(&"text")


func _named(level_name: String) -> LevelData:
	var level := LevelData.new()
	level.name = level_name
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))
	return level


func _levels() -> LevelEditorLevelsWindow:
	return _loop.get_node("%LevelEditorLevelsWindow")


func _hud() -> LevelEditorHud:
	return _loop.get_node("%LevelEditorHud")


func _stack() -> LevelEditorLayerStack:
	return _hud().layer_stack


func _key(keycode: Key, has_command: bool, has_shift: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	# Command on a Mac, Control everywhere else.
	event.ctrl_pressed = has_command
	event.meta_pressed = has_command
	event.shift_pressed = has_shift
	get_viewport().push_input(event)
