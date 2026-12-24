class_name LevelEditorController
extends LoopController
## The mouse and keyboard of the level editor: it turns the wheel, a drag of the right
## button, the left button's presses and the editor's shortcuts into what the person asks
## for, and its loop decides what to do. The editor is a desktop tool, so its shortcuts are
## read as keys with their modifiers, not as actions of the game.

## The view is asked to zoom: steps in when positive, out when negative.
signal zoom_requested(steps: float)
## The view is asked to turn round the level by [param degrees].
signal turn_requested(degrees: float)
## The left button went down at [param at], a point of the viewport. [param is_alternate]
## says Shift is held.
signal pointer_pressed(at: Vector2, is_alternate: bool)
## The pointer moved to [param at], with the left button down or not.
signal pointer_moved(at: Vector2, is_alternate: bool)
## The left button went up.
signal pointer_released
## The picked piece is asked to turn a quarter turn.
signal rotate_requested
signal save_requested
## The person asked for the levels window.
signal levels_requested
## The person asked to play the level.
signal play_requested
signal undo_requested
signal redo_requested
## The person asked to leave what is open: a window, a play-test, or the editor itself.
signal close_requested
## What the mouse was doing is called off: the window lost the keyboard and mouse, so a
## button's release may never come.
signal gesture_cancelled
## The key that opens and closes the console of text commands was pressed.
signal console_requested

## How far a drag of the right button turns the view.
const TURN_DEGREES_PER_PIXEL: float = 0.4
## How far an arrow key turns the view.
const KEY_TURN_DEGREES: float = 45.0

## Whether a window is over the editor: then only the way out is read.
var is_behind_window: bool = false:
	set(value):
		is_behind_window = value
		_is_turning = false
## Whether the level is being played in the editor: then only the keys that stop it are
## read, and the rest of the keyboard and the mouse are the game's.
var is_behind_game: bool = false:
	set(value):
		is_behind_game = value
		_is_turning = false

var _is_turning: bool = false


func _unhandled_input(event: InputEvent) -> void:
	# A key can end the loop, which takes this node out of the tree: the viewport is taken
	# before the key is read.
	var viewport: Viewport = get_viewport()
	if is_behind_window or is_behind_game:
		if event.is_pressed() and event is InputEventKey and not event.is_echo():
			var pressed: InputEventKey = event
			if _read_key_of_the_way_out(pressed):
				viewport.set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		_read_button(button)
	elif event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if _is_turning:
			turn_requested.emit(-motion.relative.x * TURN_DEGREES_PER_PIXEL)
		pointer_moved.emit(motion.position, motion.shift_pressed)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key: InputEventKey = event
		if _read_key(key):
			viewport.set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_DISABLED:
		_is_turning = false
		gesture_cancelled.emit()


func _read_button(button: InputEventMouseButton) -> void:
	match button.button_index:
		MOUSE_BUTTON_WHEEL_UP when button.pressed:
			zoom_requested.emit(1.0)
		MOUSE_BUTTON_WHEEL_DOWN when button.pressed:
			zoom_requested.emit(-1.0)
		MOUSE_BUTTON_RIGHT:
			_is_turning = button.pressed
		MOUSE_BUTTON_LEFT when button.pressed:
			pointer_pressed.emit(button.position, button.shift_pressed)
		MOUSE_BUTTON_LEFT:
			pointer_released.emit()
		_:
			pass


## Returns whether [param key] was one of the few read while something is over the editor:
## Esc, and under a play-test the shortcut that stops it.
func _read_key_of_the_way_out(key: InputEventKey) -> bool:
	if key.keycode == KEY_ESCAPE:
		close_requested.emit()
		return true
	var is_play_key: bool = key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER
	if is_behind_game and is_play_key and key.is_command_or_control_pressed():
		play_requested.emit()
		return true
	return false


## Returns whether [param key] was a shortcut of the editor.
func _read_key(key: InputEventKey) -> bool:
	var has_command: bool = key.is_command_or_control_pressed()
	# The key under Esc, whatever the keyboard prints on it.
	if key.physical_keycode == KEY_QUOTELEFT and not has_command:
		console_requested.emit()
		return true
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER when has_command:
			play_requested.emit()
		KEY_S when has_command:
			save_requested.emit()
		KEY_O when has_command:
			levels_requested.emit()
		KEY_Z when has_command and key.shift_pressed:
			redo_requested.emit()
		KEY_Y when has_command:
			redo_requested.emit()
		KEY_Z when has_command:
			undo_requested.emit()
		KEY_ESCAPE:
			close_requested.emit()
		KEY_QUOTELEFT when not has_command:
			console_requested.emit()
		KEY_R when not has_command:
			rotate_requested.emit()
		KEY_LEFT:
			turn_requested.emit(-KEY_TURN_DEGREES)
		KEY_RIGHT:
			turn_requested.emit(KEY_TURN_DEGREES)
		_:
			return false
	return true
