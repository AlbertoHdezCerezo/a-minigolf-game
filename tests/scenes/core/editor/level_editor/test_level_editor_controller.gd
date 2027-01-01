extends GdUnitTestSuite
## LevelEditorController: the keys every program undoes, redoes, saves and opens with ask for each,
## one never for another, and a tool's key with Command or Control is not the tool's, only
## while the editor has the focus and no text is being typed. What the mouse and the tool's
## keys do is seen in the loop. EDIT-06, EDIT-15, EDIT-18, EDIT-19, ARC-24.

var _controller: LevelEditorController
var _asked: Array[StringName] = []


func before_test() -> void:
	_asked = []
	_controller = auto_free(LevelEditorController.new())
	add_child(_controller)
	_controller.undo_requested.connect(func() -> void: _asked.append(&"undo"))
	_controller.redo_requested.connect(func() -> void: _asked.append(&"redo"))
	_controller.save_requested.connect(func() -> void: _asked.append(&"save"))
	_controller.levels_requested.connect(func() -> void: _asked.append(&"levels"))
	_controller.grid_toggle_requested.connect(func() -> void: _asked.append(&"grid"))
	_controller.phone_toggle_requested.connect(func() -> void: _asked.append(&"phone"))
	_controller.enabled = true


func test_the_undo_keys_ask_for_an_undo_only() -> void:
	_press(false)

	assert_array(_asked).is_equal([&"undo"])


func test_the_redo_keys_ask_for_a_redo_only() -> void:
	_press(true)

	assert_array(_asked).is_equal([&"redo"])


func test_the_save_keys_ask_for_a_save_only() -> void:
	_press(false, KEY_S)

	assert_array(_asked).is_equal([&"save"])


func test_the_keys_of_the_levels_ask_for_them_only() -> void:
	_press(false, KEY_O)

	assert_array(_asked).is_equal([&"levels"])


func test_the_keys_of_the_view_ask_for_the_grid_and_the_phone() -> void:
	for keycode: Key in [KEY_G, KEY_F]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.pressed = true
		get_viewport().push_input(key)

	assert_array(_asked).is_equal([&"grid", &"phone"])


func test_a_letter_alone_asks_for_nothing() -> void:
	for keycode: Key in [KEY_Z, KEY_S, KEY_O]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.pressed = true
		get_viewport().push_input(key)

	assert_array(_asked).is_empty()


func test_a_tools_key_with_command_or_control_is_not_the_tools() -> void:
	var held: Array[StringName] = []
	_controller.action_held.connect(
		func(action: StringName, _is: bool) -> void: held.append(action)
	)
	_controller.tiles_requested.connect(func() -> void: held.append(&"tiles"))
	for keycode: Key in [KEY_R, KEY_T]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.command_or_control_autoremap = true
		key.pressed = true
		get_viewport().push_input(key)

	assert_array(held).is_empty()


func test_without_the_focus_it_asks_for_nothing() -> void:
	_controller.enabled = false

	_press(false)

	assert_array(_asked).is_empty()


func test_a_text_being_typed_keeps_the_keys() -> void:
	var field: LineEdit = auto_free(LineEdit.new())
	add_child(field)
	field.grab_focus()
	field.edit()

	_press(false)

	assert_array(_asked).is_empty()


## Presses a letter with Command on a Mac and Control elsewhere, and with Shift for a redo.
func _press(has_shift: bool, keycode: Key = KEY_Z) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.command_or_control_autoremap = true
	key.shift_pressed = has_shift
	key.pressed = true
	get_viewport().push_input(key)
