class_name UiChoice
extends UiPanel
## One of several: a tool's mode, the tools themselves. It makes a button for each option
## and owns which one is on, so no two can be. Joined, it is one outline with the options
## inside; apart, a row or a column of buttons. A press on the option already picked does
## nothing, and an option picked from code is shown and says nothing. Its scene holds a
## disabled DraggableControl named Wiring: the router and the fingertip size given to it
## reach the buttons it makes. ARC-21, ARC-11.

## The player picked another option.
signal picked(index: int)

const BUTTON: PackedScene = preload("res://lib/ui/components/ui_button.tscn")
const ICON_BUTTON: PackedScene = preload("res://lib/ui/components/ui_icon_button.tscn")

## The words of each option. One with no words is an icon alone.
@export var options: PackedStringArray = []:
	set(value):
		options = value
		_build()
## The icon of each option, if any.
@export var icons: Array[Texture2D] = []:
	set(value):
		icons = value
		_build()
## What each option does, for a tip.
@export var hints: PackedStringArray = []:
	set(value):
		hints = value
		_build()
## The option that is on.
@export var picked_index: int = 0:
	set(value):
		picked_index = value
		_show_picked()
## Whether the options share one outline, or are buttons apart.
@export var is_joined: bool = true:
	set(value):
		is_joined = value
		_build()
## Whether the options are one under the other.
@export var is_vertical: bool = false:
	set(value):
		is_vertical = value
		_build()
## How tall each option is, as a step of the theme's control sizes.
@export var size_step: UiScalesConfig.ControlSize = UiScalesConfig.ControlSize.MD:
	set(value):
		size_step = value
		_build()
## The space between options that are apart.
@export_range(0, 32, 1, "suffix:px") var gap: int = 6:
	set(value):
		gap = value
		_build()

var _buttons: Array[UiPressable] = []

@onready var _option_box: BoxContainer = %Options
@onready var _wiring: DraggableControl = %Wiring


func _ready() -> void:
	super()
	_build()


## Returns the button of the option at [param index].
func get_button(index: int) -> UiPressable:
	return _buttons[index]


## Makes a button for each option again.
func _build() -> void:
	if not is_node_ready():
		return
	for button: UiPressable in _buttons:
		_option_box.remove_child(button)
		button.queue_free()
	_buttons.clear()
	has_padding = false
	opacity = 1.0 if is_joined else 0.0
	_option_box.vertical = is_vertical
	_option_box.add_theme_constant_override(&"separation", 0 if is_joined else gap)
	for index: int in maxi(options.size(), icons.size()):
		var button: UiPressable = _make_button(index)
		button.kind = UiPressable.Kind.BARE if is_joined else UiPressable.Kind.OUTLINE
		button.hint = hints[index] if index < hints.size() else ""
		button.router = _wiring.router
		button.input_config = _wiring.input_config
		button.pressed.connect(_on_button_pressed.bind(index))
		_option_box.add_child(button)
		_buttons.append(button)
	_show_picked()


func _make_button(index: int) -> UiPressable:
	var words: String = options[index] if index < options.size() else ""
	var icon: Texture2D = icons[index] if index < icons.size() else null
	if words.is_empty():
		var icon_button: UiIconButton = ICON_BUTTON.instantiate()
		icon_button.icon = icon
		icon_button.size_step = size_step
		return icon_button
	var button: UiButton = BUTTON.instantiate()
	button.text = words
	button.icon = icon
	button.size_step = size_step
	return button


func _show_picked() -> void:
	for index: int in _buttons.size():
		_buttons[index].is_on = index == picked_index


func _on_button_pressed(index: int) -> void:
	if index == picked_index:
		return
	picked_index = index
	picked.emit(index)
