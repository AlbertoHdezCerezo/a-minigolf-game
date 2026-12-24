class_name LevelEditorTools
extends HBoxContainer
## The tools of the editor at the right of its HUD: a column of round buttons, one of
## them picked, under their heading. Beside the picked tool, on its left and level with
## it, is the place its own options go, which whoever owns the tools fills. It shows the
## tools it is given and says which one the person picks. ARC-21.

## The person picked the tool at [param index].
signal picked(index: int)

## What each tool shows on its button.
@export var icons: Array[Texture2D] = []:
	set(value):
		icons = value
		_show_tools()
## What each tool is called, for its tip.
@export var hints: PackedStringArray = []:
	set(value):
		hints = value
		_show_tools()
## The key that picks each tool, for its tip.
@export var keys: PackedStringArray = []:
	set(value):
		keys = value
		_show_tools()
## The tool that is picked.
@export var picked_index: int = 0:
	set(value):
		picked_index = value
		_show_picked()

@onready var _choice: UiChoice = %Choice
@onready var _options: VBoxContainer = %Options
@onready var _drop: Control = %Drop


func _ready() -> void:
	_choice.picked.connect(_on_choice_picked)
	# Deferred: the buttons have their places only once the column is laid out.
	_choice.sort_children.connect(_place_options, CONNECT_DEFERRED)
	_show_tools()


## Returns where the picked tool's options go: a column that ends at the tools.
func get_options() -> VBoxContainer:
	return _options


## Makes the buttons again. Only what the tools are does: a pick keeps the buttons.
func _show_tools() -> void:
	if not is_node_ready():
		return
	if _choice.icons != icons:
		_choice.icons = icons
	if _choice.hints != hints:
		_choice.hints = hints
	for index: int in icons.size():
		_choice.get_button(index).hint_key = keys[index] if index < keys.size() else ""
	_show_picked()


func _show_picked() -> void:
	if not is_node_ready():
		return
	_choice.picked_index = picked_index
	# Deferred: the column lays its buttons out at the end of the frame.
	_place_options.call_deferred()


## Drops the options to the height of the picked tool's button.
func _place_options() -> void:
	if icons.is_empty() or picked_index < 0 or picked_index >= icons.size():
		_drop.custom_minimum_size.y = 0.0
		return
	var button: Control = _choice.get_button(picked_index)
	_drop.custom_minimum_size.y = maxf(button.global_position.y - global_position.y, 0.0)


func _on_choice_picked(index: int) -> void:
	picked_index = index
	picked.emit(index)
