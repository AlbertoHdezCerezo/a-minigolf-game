class_name LevelEditorController
extends LoopController
## The keyboard of the level editor: it says what the person asks for, and its loop decides
## what to do. A text being typed has its own undo first. EDIT-06, ARC-24.

signal undo_requested
signal redo_requested

## The actions Godot has for the keys every program undoes and redoes with.
const UNDO_ACTION: StringName = &"ui_undo"
const REDO_ACTION: StringName = &"ui_redo"


func _unhandled_key_input(event: InputEvent) -> void:
	# Exact: Shift tells redo from undo.
	if event.is_action_pressed(UNDO_ACTION, true, true):
		undo_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(REDO_ACTION, true, true):
		redo_requested.emit()
		get_viewport().set_input_as_handled()
