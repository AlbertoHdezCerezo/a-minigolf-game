extends GdUnitTestSuite
## LevelEditorLoop, as the real scene: it opens its level, the layer stack and the buttons
## change the level through edits that undo, the view's controls work, and it ends when the
## person leaves.

const EDITOR: PackedScene = preload("res://scenes/core/level_editor/level_editor_loop.tscn")

var _loop: LevelEditorLoop
var _outcomes: Array[StringName]


func before_test() -> void:
	_loop = auto_free(EDITOR.instantiate())
	# The test run keeps its window.
	_loop.window_size = Vector2i.ZERO
	add_child(_loop)
	_outcomes = []
	_loop.ended.connect(
		func(outcome: StringName, _data: Dictionary) -> void: _outcomes.append(outcome)
	)
	_loop.controller.enabled = true


func test_it_opens_the_level_of_its_file() -> void:
	_loop.start()

	assert_str(_loop.session.level.name).is_equal("First tiles")
	assert_int(_stack().get_child_count()).is_equal(_loop.session.level.layers.size() + 2)


func test_it_opens_the_level_it_is_started_with() -> void:
	var level := LevelData.new()
	level.name = "Given"

	_loop.start({LevelEditorLoop.LEVEL: level})

	assert_object(_loop.session.level).is_same(level)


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


func test_the_stack_picks_and_hides_layers() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_loop.add_layer(1)

	_stack().layer_picked.emit(0)
	_stack().layer_hidden_changed.emit(1, true)

	assert_int(_loop.session.active_layer).is_equal(0)
	assert_bool(_loop.session.is_layer_hidden(1)).is_true()
	assert_bool(_loop.session.history.can_undo()).is_true()


func test_the_keyboard_undoes_and_redoes() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_loop.add_layer(1)

	_key(KEY_Z, true, false)
	assert_int(_loop.session.level.layers.size()).is_equal(1)

	_key(KEY_Z, true, true)
	assert_int(_loop.session.level.layers.size()).is_equal(2)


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


func test_a_drag_of_the_ramp_tool_places_a_ramp_that_climbs_the_way_of_the_drag() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_hud().tool_picked.emit(2)

	_pointer(Vector2i(0, 0), true)
	_pointer(Vector2i(0, 3))
	_release()

	var ramp: LevelTile = _loop.session.level.tile_at(0, Vector2i(0, 1))
	assert_str(ramp.tile).is_equal("ramp_1")
	assert_int(ramp.turns).is_equal(1)


func test_escape_calls_off_a_drag_before_it_leaves_the_editor() -> void:
	_loop.start({LevelEditorLoop.LEVEL: LevelData.new()})
	_pointer(Vector2i(0, 0), true)
	_pointer(Vector2i(2, 1))

	_key(KEY_ESCAPE, false, false)
	_release()

	assert_int(_loop.session.level.layers[0].tiles.size()).is_equal(0)
	assert_array(_outcomes).is_empty()
	assert_bool(_loop.session.history.can_undo()).is_false()


func test_leaving_ends_the_editor() -> void:
	_loop.start()

	_key(KEY_ESCAPE, false, false)

	assert_array(_outcomes).is_equal([LevelEditorLoop.CLOSED])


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
