class_name LevelEditorTools
extends HBoxContainer
## The tools of the editor at the right of its HUD: a column of round buttons, one of
## them picked, under their heading. Beside the picked tool, on its left and level with
## it, is the place its own options go, which whoever owns the tools fills. The options
## take room at its side only: however many they are, and whichever tool is picked, the
## tools stay where they are. It shows the tools it is given and says which one the
## person picks, and when the picked one is pressed again. ARC-21.

## The person picked the tool at [param index].
signal picked(index: int)
## The person pressed the tool at [param index], which was already picked.
signal pressed_again(index: int)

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
@onready var _option_place: Control = %OptionPlace


func _ready() -> void:
	_choice.picked.connect(_on_choice_picked)
	_choice.pressed_again.connect(pressed_again.emit)
	# Deferred: the buttons have their places only once the column is laid out.
	_choice.sort_children.connect(_place_options, CONNECT_DEFERRED)
	_options.minimum_size_changed.connect(_place_options, CONNECT_DEFERRED)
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


## Puts the options at the height of the picked tool's button, or as low as the tools go
## when they are taller than that leaves, but never above the first tool's button, as wide
## as they need and no taller than they are: their place gives them width, never height.
func _place_options() -> void:
	var wanted: Vector2 = _options.get_combined_minimum_size()
	_option_place.custom_minimum_size.x = wanted.x
	_options.size = wanted
	if icons.is_empty() or picked_index < 0 or picked_index >= icons.size():
		_options.position = Vector2.ZERO
		return
	var place_top: float = _option_place.global_position.y
	var drop: float = _choice.get_button(picked_index).global_position.y - place_top
	# Options too tall to hang from a low tool end with the tools, not under them, and
	# never start above the first tool: the heading over the tools is not one.
	drop = minf(drop, _option_place.size.y - wanted.y)
	var first_top: float = _choice.get_button(0).global_position.y - place_top
	_options.position = Vector2(0.0, maxf(drop, first_top))


func _on_choice_picked(index: int) -> void:
	picked_index = index
	picked.emit(index)
