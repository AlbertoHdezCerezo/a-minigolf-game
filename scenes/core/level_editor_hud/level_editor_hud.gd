class_name LevelEditorHud
extends UiRoot
## What the level editor draws over its view, and the root of its UI: controls of the UI
## library over the sky, in the dense theme of the tools, with no panel behind them. At
## the top right it has whether the level is saved, undo, redo, save and play. It shows
## what it is told and asks for what the person presses; whoever owns it decides what to
## do. Its spaces are steps of its theme. A tool for the desktop: it keeps no safe area,
## and given no settings it makes its own at their defaults. ARC-21, ARC-20.

## The person asked to undo the last change.
signal undo_requested
## The person asked to do again the change last undone.
signal redo_requested
## The person asked to save the level.
signal save_requested
## The person asked to play the level.
signal play_requested

## What the save state says of a level with no change to save, and of one with some.
const SAVED: String = "Saved"
const NOT_SAVED: String = "Not saved"
## What goes between the two parts of the save state.
const JOIN: String = " · "

## Whether there is a change to undo.
@export var can_undo: bool = false:
	set(value):
		can_undo = value
		_show()
## Whether there is a change to do again.
@export var can_redo: bool = false:
	set(value):
		can_redo = value
		_show()
## Whether the level has no change that is not saved.
@export var is_saved: bool = true:
	set(value):
		is_saved = value
		_show()
## The file the level is saved in, when it has one.
@export var file_name: String = "":
	set(value):
		file_name = value
		_show()

@onready var _top_right: HBoxContainer = %TopRight
@onready var _save_state: UiChip = %SaveState
@onready var _undo: UiIconButton = %Undo
@onready var _redo: UiIconButton = %Redo
@onready var _save: UiIconButton = %Save
@onready var _play: UiIconButton = %Play
@onready var _tooltip: UiTooltip = %Tooltip


func _ready() -> void:
	if settings == null:
		# The tools have no settings screen: given none, the HUD makes its own, which
		# builds its theme.
		settings = UiSettings.new()
	else:
		super()
	_place()
	_undo.pressed.connect(undo_requested.emit)
	_redo.pressed.connect(redo_requested.emit)
	_save.pressed.connect(save_requested.emit)
	_play.pressed.connect(play_requested.emit)
	UiTooltip.connect_all_in(self, _tooltip)
	_show()


## Puts its places a large space from the sides of the screen, with the usual space
## between what is in them.
func _place() -> void:
	if ui_theme == null or ui_theme.scales == null:
		return
	var scales: UiScalesConfig = ui_theme.scales
	_top_right.add_theme_constant_override(&"separation", scales.space_md)
	# It is anchored to the corner and grows away from it.
	_top_right.offset_left = -scales.space_xl
	_top_right.offset_right = -scales.space_xl
	_top_right.offset_top = scales.space_lg
	_top_right.offset_bottom = scales.space_lg


func _show() -> void:
	if not is_node_ready():
		return
	_undo.is_disabled = not can_undo
	_redo.is_disabled = not can_redo
	var state: String = SAVED if is_saved else NOT_SAVED
	_save_state.text = state if file_name.is_empty() else state + JOIN + file_name
	_save_state.tone = UiChip.Tone.POSITIVE if is_saved else UiChip.Tone.DANGER
