class_name LevelEditorLayerHintToggles
extends HBoxContainer
## A row of buttons over the layers that show or hide each hint of what layer a tile is on.
## EDIT-05, ARC-21.

## The buttons, in the order they have in the toolbar.
enum Hint { HIGHLIGHT, NUMBERS, SET_APART, HEIGHT }

## The hints it shows and changes.
var hints := LevelEditorLayerHints.new():
	set(value):
		hints.changed.disconnect(_show)
		hints = value
		hints.changed.connect(_show)
		_show()

@onready var _toolbar: UiToolbar = %Toolbar


func _init() -> void:
	hints.changed.connect(_show)


func _ready() -> void:
	_toolbar.toggled.connect(_on_toolbar_toggled)
	_show()


func _show() -> void:
	if is_node_ready():
		var on: Array[bool] = []
		on.resize(Hint.size())
		on[Hint.HIGHLIGHT] = hints.is_active_layer_highlighted
		on[Hint.NUMBERS] = hints.are_layers_numbered
		on[Hint.SET_APART] = hints.are_layers_below_set_apart
		on[Hint.HEIGHT] = hints.is_placement_height_shown
		_toolbar.on = on


func _on_toolbar_toggled(index: int, is_on: bool) -> void:
	match index:
		Hint.HIGHLIGHT:
			hints.is_active_layer_highlighted = is_on
		Hint.NUMBERS:
			hints.are_layers_numbered = is_on
		Hint.SET_APART:
			hints.are_layers_below_set_apart = is_on
		Hint.HEIGHT:
			hints.is_placement_height_shown = is_on
		_:
			push_error("The hints of the layers have no button %d." % index)
