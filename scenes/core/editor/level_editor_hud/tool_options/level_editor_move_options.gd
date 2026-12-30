class_name LevelEditorMoveOptions
extends VBoxContainer
## The options of the Move tool, beside it in the editor's HUD: a button that puts the
## level back in the middle of the phone's frame, and how many tiles fall outside the
## frame, when some do. It shows what it is told and says what the person asks. ARC-21.

## The person asked to put the level in the middle of the frame.
signal centre_requested

## What it says of the tiles outside the frame.
const OUTSIDE: StringName = &"editor.move.outside"

## How many tiles fall outside the frame.
@export var outside_count: int = 0:
	set(value):
		outside_count = value
		_show()

@onready var _centre: UiButton = %Centre
@onready var _outside: UiChip = %Outside


func _ready() -> void:
	_centre.pressed.connect(centre_requested.emit)
	_show()


func _show() -> void:
	if not is_node_ready():
		return
	_outside.visible = outside_count > 0
	var words: String = tr_n(OUTSIDE, OUTSIDE, outside_count)
	_outside.text = words.format({count = outside_count})
