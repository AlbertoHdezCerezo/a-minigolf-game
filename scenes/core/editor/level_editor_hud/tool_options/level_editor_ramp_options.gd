class_name LevelEditorRampOptions
extends VBoxContainer
## The options of the Ramp tool, beside it in the editor's HUD: what the tool waits for
## next, in a few words, and a button that starts the ramp over. A ramp is made in steps,
## so the words change as the person goes. It shows the words it is given and says when
## the person starts over. ARC-21.

## The person asked to start the ramp over.
signal start_over_requested

## What the tool waits for.
@export var step_hint: String = "":
	set(value):
		step_hint = value
		_show()
## Whether a ramp is begun, so there is something to start over.
@export var is_begun: bool = false:
	set(value):
		is_begun = value
		_show()

@onready var _hint: Label = %Hint
@onready var _start_over: UiButton = %StartOver


func _ready() -> void:
	_start_over.pressed.connect(start_over_requested.emit)
	_show()


func _show() -> void:
	if not is_node_ready():
		return
	_hint.text = step_hint
	_hint.visible = not step_hint.is_empty()
	_start_over.is_disabled = not is_begun
