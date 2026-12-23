class_name LevelEditorLayerStack
extends VBoxContainer
## The layers of the level as a stack of rows, the highest on top. The layer the tools act on
## is shown in full and the others faded. A row picks its layer, hides or shows it, moves it
## up or down and removes it; the + above and below the stack adds a layer at the top or at
## the bottom. It only asks: the editor's loop changes the level.

signal layer_picked(index: int)
## A new layer is asked for at [param index]: 0 is the bottom.
signal layer_added(index: int)
signal layer_removed(index: int)
signal layer_moved(from: int, to: int)
signal layer_hidden_changed(index: int, is_hidden: bool)

## How faded the rows of the other layers are.
const FADED: float = 0.5

var _count: int = 0
## What is shown, to leave the rows alone when nothing changed.
var _shown: Array = []


func _init() -> void:
	add_theme_constant_override(&"separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows [param count] layers, [param active] the one the tools act on. [param hidden] says
## which are hidden, by layer.
func show_layers(count: int, active: int, hidden: Array[bool]) -> void:
	var asked: Array = [count, active, hidden.duplicate()]
	if asked == _shown:
		return
	_shown = asked
	_count = count
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var add_top: Button = LevelEditorWidgets.pill("+", "Add a layer on top", true)
	add_top.name = &"AddTop"
	add_top.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_top.pressed.connect(func() -> void: layer_added.emit(_count))
	add_child(add_top)
	for index: int in range(count - 1, -1, -1):
		add_child(_row(index, index == active, hidden[index]))
	var add_bottom: Button = LevelEditorWidgets.pill("+", "Add a layer at the bottom", true)
	add_bottom.name = &"AddBottom"
	add_bottom.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_bottom.pressed.connect(func() -> void: layer_added.emit(0))
	add_child(add_bottom)


func _row(index: int, is_active: bool, is_hidden: bool) -> Control:
	var row: BoxContainer = LevelEditorWidgets.box(false, 4)
	row.name = "Layer%d" % index
	row.modulate.a = 1.0 if is_active else FADED
	var pick: Button = LevelEditorWidgets.toggle(str(index + 1), "Work on layer %d" % (index + 1))
	pick.name = &"Pick"
	pick.set_pressed_no_signal(is_active)
	pick.custom_minimum_size.x = 44.0
	pick.pressed.connect(func() -> void: layer_picked.emit(index))
	row.add_child(pick)
	var eye: Button = LevelEditorWidgets.pill(
		"Show" if is_hidden else "Hide", "Show or hide this layer in the editor", true
	)
	eye.name = &"Eye"
	eye.pressed.connect(func() -> void: layer_hidden_changed.emit(index, not is_hidden))
	row.add_child(eye)
	var up: Button = LevelEditorWidgets.pill("Up", "Move this layer up", true)
	up.name = &"Up"
	up.disabled = index >= _count - 1
	up.pressed.connect(func() -> void: layer_moved.emit(index, index + 1))
	row.add_child(up)
	var down: Button = LevelEditorWidgets.pill("Down", "Move this layer down", true)
	down.name = &"Down"
	down.disabled = index <= 0
	down.pressed.connect(func() -> void: layer_moved.emit(index, index - 1))
	row.add_child(down)
	var remove: Button = LevelEditorWidgets.pill("x", "Remove this layer and its tiles", true)
	remove.name = &"Remove"
	remove.disabled = _count <= 1
	remove.pressed.connect(func() -> void: layer_removed.emit(index))
	row.add_child(remove)
	return row
