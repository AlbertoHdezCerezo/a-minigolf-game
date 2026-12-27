class_name UiBlankSlate
extends VBoxContainer
## What stands where there is nothing to show: an icon, a title, a note that says why or
## what to do, and a button that is the way out. Each part shows only when it is given.
## ARC-21.

## The person pressed its button.
signal action_pressed

## Its icon.
@export var icon: Texture2D:
	set(value):
		icon = value
		_show()
## What is missing, in a few words.
@export var title: String = "":
	set(value):
		title = value
		_show()
## Why, or what to do about it, in a quieter ink.
@export var note: String = "":
	set(value):
		note = value
		_show()
## The words of its button. Without them it has none.
@export var action_label: String = "":
	set(value):
		action_label = value
		_show()

@onready var _icon: UiIcon = %Icon
@onready var _title: Label = %Title
@onready var _note: Label = %Note
@onready var _action: UiButton = %Action


func _ready() -> void:
	_action.pressed.connect(action_pressed.emit)
	_show()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show()


func _show() -> void:
	if not is_node_ready():
		return
	_icon.picture = icon
	_icon.visible = icon != null
	_icon.self_modulate = UiThemeConfig.ink_in(self, UiThemeConfig.INK_QUIET)
	_title.text = title
	_title.visible = not title.is_empty()
	_note.text = note
	_note.visible = not note.is_empty()
	_action.text = action_label
	_action.visible = not action_label.is_empty()
