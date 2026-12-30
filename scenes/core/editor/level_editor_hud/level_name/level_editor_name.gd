class_name LevelEditorName
extends HBoxContainer
## The name of the level at the top of the editor's HUD, with a pencil to type it anew
## and a button for the levels. While it is typed, a line takes the place of the name,
## with a tick that keeps it, as Enter and a press elsewhere do, and a cross that gives
## it up, as Esc does. An empty name, or the same one, changes nothing. It shows the
## name it is given and asks for what the person does. ARC-21.

## The person typed another name.
signal name_typed(text: String)
## The person asked for the levels.
signal levels_requested

## The level's name.
@export var level_name: String = "":
	set(value):
		level_name = value
		_show()

@onready var _title: Label = %Title
@onready var _field: UiTextField = %Field
@onready var _rename: UiIconButton = %Rename
@onready var _keep: UiIconButton = %Keep
@onready var _give_up: UiIconButton = %GiveUp
@onready var _levels: UiButton = %Levels


func _ready() -> void:
	_rename.pressed.connect(start_renaming)
	_levels.pressed.connect(levels_requested.emit)
	_field.submitted.connect(_on_field_submitted)
	_field.cancelled.connect(_stop_renaming)
	_field.add_companion(_keep)
	_field.add_companion(_give_up)
	_keep.pressed.connect(_field.keep)
	_give_up.pressed.connect(_field.give_up)
	_stop_renaming()
	_show()


## Whether the name is being typed.
func is_renaming() -> bool:
	return is_node_ready() and _field.visible


## Puts the line in place of the name, with the name in it to type over.
func start_renaming() -> void:
	_field.text = level_name
	_show_renaming(true)
	_field.start_typing()


func _stop_renaming() -> void:
	_show_renaming(false)


func _show_renaming(is_typed: bool) -> void:
	_field.visible = is_typed
	_keep.visible = is_typed
	_give_up.visible = is_typed
	_title.visible = not is_typed
	_rename.visible = not is_typed
	_levels.visible = not is_typed


func _show() -> void:
	if is_node_ready():
		_title.text = level_name


func _on_field_submitted(text: String) -> void:
	_stop_renaming()
	var typed: String = text.strip_edges()
	if typed.is_empty() or typed == level_name:
		return
	name_typed.emit(typed)
