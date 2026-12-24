class_name LevelEditorAreaOptions
extends VBoxContainer
## The options of the Area tool, beside it in the editor's HUD: whether a drag draws an
## area of floor or erases one, and whether an area drawn gets walls round it. It shows
## what it is told and says what the person picks. ARC-21.

## The person picked drawing, or erasing.
signal erasing_picked(is_erasing: bool)
## The person turned the walls on or off.
signal walls_toggled(has_walls: bool)

## Whether a drag erases.
@export var is_erasing: bool = false:
	set(value):
		is_erasing = value
		_show()
## Whether an area drawn gets walls round it.
@export var has_walls: bool = true:
	set(value):
		has_walls = value
		_show()

@onready var _mode: UiChoice = %Mode
@onready var _walls: UiButton = %Walls


func _ready() -> void:
	_mode.picked.connect(_on_mode_picked)
	_walls.pressed.connect(_on_walls_pressed)
	_show()


func _show() -> void:
	if not is_node_ready():
		return
	_mode.picked_index = 1 if is_erasing else 0
	_walls.is_on = has_walls
	# Walls come with what is drawn: erasing has none to give.
	_walls.is_disabled = is_erasing


func _on_mode_picked(index: int) -> void:
	is_erasing = index == 1
	erasing_picked.emit(is_erasing)


func _on_walls_pressed() -> void:
	has_walls = _walls.is_on
	walls_toggled.emit(has_walls)
