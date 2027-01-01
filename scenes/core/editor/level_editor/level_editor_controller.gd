class_name LevelEditorController
extends LoopController
## The mouse and the keyboard of the level editor: it says what the person asks for, and its
## loop decides what to do. A press on the HUD, or a key typed in a text, is not for the
## level and never gets here. EDIT-06, ARC-24.

signal undo_requested
signal redo_requested
signal save_requested
## The levels are asked for, to open another one.
signal levels_requested
## The grid is to show, or to hide.
signal grid_toggle_requested
## The outline of the phone is to show, or to hide.
signal phone_toggle_requested
## The left button went down over the level, [param at] in the pixels of the viewport.
## [param is_erasing] says Shift is held: the tool does its opposite.
signal pointer_pressed(at: Vector2, is_erasing: bool)
## The pointer moved over the level, with the button down or not.
signal pointer_moved(at: Vector2, is_erasing: bool)
## The left button went up.
signal pointer_released
## The tiles are asked for, or are to be put away.
signal tiles_requested
## What is being done is called off.
signal cancel_requested
## The key of [param action] went down or up.
signal action_held(action: StringName, is_held: bool)

## The actions Godot has for the keys every program undoes and redoes with.
const UNDO_ACTION: StringName = &"ui_undo"
const REDO_ACTION: StringName = &"ui_redo"
## The actions of the tools that are held or pressed.
const ERASE: StringName = &"erase"
const TURN: StringName = &"turn"
const HELD_KEYS: Dictionary[Key, StringName] = {KEY_SHIFT: ERASE, KEY_R: TURN}
const TILES_KEY: Key = KEY_T
const GRID_KEY: Key = KEY_G
const PHONE_KEY: Key = KEY_F
const CANCEL_KEY: Key = KEY_ESCAPE
## With Command on a Mac and Control elsewhere.
const SAVE_KEY: Key = KEY_S
const LEVELS_KEY: Key = KEY_O

var _is_pressed: bool = false


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_is_pressed = true
			pointer_pressed.emit(button.position, button.shift_pressed)
		else:
			_release()
	var motion := event as InputEventMouseMotion
	if motion != null:
		if not motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			# Let go where the window could not see it.
			_release()
		pointer_moved.emit(motion.position, motion.shift_pressed)


func _unhandled_key_input(event: InputEvent) -> void:
	# Exact: Shift tells redo from undo.
	if event.is_action_pressed(UNDO_ACTION, true, true):
		undo_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(REDO_ACTION, true, true):
		redo_requested.emit()
		get_viewport().set_input_as_handled()
	else:
		_read_key(event as InputEventKey)


func _release() -> void:
	if _is_pressed:
		_is_pressed = false
		pointer_released.emit()


func _read_key(key: InputEventKey) -> void:
	if key.echo:
		return
	# A key let go is always said, so none stays held. Shift can be held with any of them.
	if key.pressed and key.is_command_or_control_pressed():
		if key.keycode == SAVE_KEY:
			save_requested.emit()
		elif key.keycode == LEVELS_KEY:
			levels_requested.emit()
		return
	if key.keycode in HELD_KEYS:
		action_held.emit(HELD_KEYS[key.keycode], key.pressed)
	elif key.pressed:
		_read_pressed_key(key.keycode)


func _read_pressed_key(key: Key) -> void:
	match key:
		TILES_KEY:
			tiles_requested.emit()
		GRID_KEY:
			grid_toggle_requested.emit()
		PHONE_KEY:
			phone_toggle_requested.emit()
		CANCEL_KEY:
			cancel_requested.emit()
		_:
			pass
