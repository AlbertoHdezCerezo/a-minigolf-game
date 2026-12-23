extends GdUnitTestSuite
## LevelEditorController: the wheel zooms, a drag of the right button and the arrow keys turn
## the view, and the shortcuts ask for undo, redo and to leave.

var _controller: LevelEditorController
var _asked: Array[String]


func before_test() -> void:
	_controller = auto_free(LevelEditorController.new())
	add_child(_controller)
	_controller.enabled = true
	_asked = []
	_controller.zoom_requested.connect(func(steps: float) -> void: _asked.append("zoom %d" % steps))
	_controller.turn_requested.connect(
		func(degrees: float) -> void: _asked.append("turn %d" % roundi(degrees))
	)
	_controller.undo_requested.connect(func() -> void: _asked.append("undo"))
	_controller.redo_requested.connect(func() -> void: _asked.append("redo"))
	_controller.close_requested.connect(func() -> void: _asked.append("close"))
	_controller.console_requested.connect(func() -> void: _asked.append("console"))
	_controller.pointer_pressed.connect(
		func(at: Vector2, is_alternate: bool) -> void:
			_asked.append("press %s %s" % [at, is_alternate])
	)
	_controller.pointer_moved.connect(
		func(at: Vector2, is_alternate: bool) -> void:
			_asked.append("move %s %s" % [at, is_alternate])
	)
	_controller.pointer_released.connect(func() -> void: _asked.append("release"))
	_controller.rotate_requested.connect(func() -> void: _asked.append("rotate"))
	_controller.save_requested.connect(func() -> void: _asked.append("save"))
	_controller.levels_requested.connect(func() -> void: _asked.append("levels"))
	_controller.play_requested.connect(func() -> void: _asked.append("play"))


func test_the_wheel_zooms_in_and_out() -> void:
	_button(MOUSE_BUTTON_WHEEL_UP, true)
	_button(MOUSE_BUTTON_WHEEL_DOWN, true)

	assert_array(_asked).is_equal(["zoom 1", "zoom -1"])


func test_a_drag_of_the_right_button_turns_the_view() -> void:
	_move(Vector2(50.0, 0.0))
	_button(MOUSE_BUTTON_RIGHT, true)
	_move(Vector2(50.0, 0.0))
	_button(MOUSE_BUTTON_RIGHT, false)
	_move(Vector2(50.0, 0.0))

	(
		assert_array(_asked.filter(func(asked: String) -> bool: return asked.begins_with("turn")))
		. is_equal(["turn -20"])
	)


func test_the_left_button_presses_moves_and_releases_the_pointer() -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(30.0, 40.0)
	press.shift_pressed = true
	get_viewport().push_input(press, true)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(50.0, 60.0)
	get_viewport().push_input(motion, true)
	_button(MOUSE_BUTTON_LEFT, false)

	assert_array(_asked).is_equal(["press (30.0, 40.0) true", "move (50.0, 60.0) false", "release"])


func test_the_shortcuts_ask_for_undo_redo_and_to_leave(
	keycode: Key,
	has_command: bool,
	has_shift: bool,
	asked: String,
	_test_parameters := [
		[KEY_S, true, false, "save"],
		[KEY_O, true, false, "levels"],
		[KEY_ENTER, true, false, "play"],
		[KEY_Z, true, false, "undo"],
		[KEY_Z, true, true, "redo"],
		[KEY_Y, true, false, "redo"],
		[KEY_ESCAPE, false, false, "close"],
		[KEY_QUOTELEFT, false, false, "console"],
		[KEY_R, false, false, "rotate"],
		[KEY_LEFT, false, false, "turn -45"],
		[KEY_RIGHT, false, false, "turn 45"],
	]
) -> void:
	_key(keycode, has_command, has_shift)

	assert_array(_asked).is_equal([asked])


func test_the_key_under_escape_opens_the_console_whatever_it_prints() -> void:
	# On a Spanish keyboard that key prints "º", and the backquote is somewhere else.
	var event := InputEventKey.new()
	event.physical_keycode = KEY_QUOTELEFT
	event.keycode = KEY_SECTION
	event.pressed = true

	get_viewport().push_input(event)

	assert_array(_asked).is_equal(["console"])


func test_a_plain_letter_asks_for_nothing() -> void:
	_key(KEY_Z, false, false)

	assert_array(_asked).is_empty()


func test_under_a_play_test_only_the_keys_that_stop_it_are_read() -> void:
	_controller.is_behind_game = true

	_key(KEY_R, false, false)
	_key(KEY_Z, true, false)
	_key(KEY_LEFT, false, false)
	_button(MOUSE_BUTTON_WHEEL_UP, true)
	_button(MOUSE_BUTTON_LEFT, true)
	assert_array(_asked).is_empty()

	_key(KEY_ENTER, true, false)
	_key(KEY_ESCAPE, false, false)
	assert_array(_asked).is_equal(["play", "close"])


func test_losing_the_window_calls_the_gesture_off_and_stops_the_turn() -> void:
	_controller.gesture_cancelled.connect(func() -> void: _asked.append("cancelled"))
	_button(MOUSE_BUTTON_RIGHT, true)

	_controller.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_bool(_asked.has("cancelled")).is_true()
	_asked.clear()
	_move(Vector2(10.0, 0.0))

	for asked: String in _asked:
		assert_str(asked).not_contains("turn")


func _button(index: MouseButton, is_pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = is_pressed
	get_viewport().push_input(event)


func _move(by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = by
	# In the viewport's own space: the window of a test run is stretched.
	get_viewport().push_input(event, true)


func _key(keycode: Key, has_command: bool, has_shift: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	# Command on a Mac, Control everywhere else.
	event.ctrl_pressed = has_command
	event.meta_pressed = has_command
	event.shift_pressed = has_shift
	get_viewport().push_input(event)
