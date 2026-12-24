class_name LevelEditorMoveOptions
extends VBoxContainer
## The options of the Move tool, beside it in the editor's HUD: a button that puts the
## level back in the middle of the phone's frame, and how many tiles fall outside the
## frame, when some do. It shows what it is told and says what the person asks. ARC-21.

## The person asked to put the level in the middle of the frame.
signal centre_requested

## What it says of one tile outside the frame.
const ONE_OUTSIDE: String = "1 tile outside"
## What it says of more than one.
const MANY_OUTSIDE: String = "%d tiles outside"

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
	_outside.text = ONE_OUTSIDE if outside_count == 1 else MANY_OUTSIDE % outside_count
