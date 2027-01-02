class_name LevelEditorLayerHintToggles
extends HBoxContainer
## A row of buttons over the layers that show or hide each hint of what layer a tile is on.
## EDIT-05, ARC-21.

## The hints it shows and changes.
var hints := LevelEditorLayerHints.new():
	set(value):
		hints.changed.disconnect(_show)
		hints = value
		hints.changed.connect(_show)
		_show()

@onready var _grey: UiIconButton = %Grey
@onready var _numbers: UiIconButton = %Numbers
@onready var _glass: UiIconButton = %Glass
@onready var _height: UiIconButton = %Height


func _init() -> void:
	hints.changed.connect(_show)


func _ready() -> void:
	_grey.pressed.connect(func() -> void: hints.is_active_layer_highlighted = _grey.is_on)
	_numbers.pressed.connect(func() -> void: hints.are_layers_numbered = _numbers.is_on)
	_glass.pressed.connect(func() -> void: hints.are_layers_below_set_apart = _glass.is_on)
	_height.pressed.connect(func() -> void: hints.is_placement_height_shown = _height.is_on)
	_show()


func _show() -> void:
	if not is_node_ready():
		return
	_grey.is_on = hints.is_active_layer_highlighted
	_numbers.is_on = hints.are_layers_numbered
	_glass.is_on = hints.are_layers_below_set_apart
	_height.is_on = hints.is_placement_height_shown
