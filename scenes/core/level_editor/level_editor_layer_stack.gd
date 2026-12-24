class_name LevelEditorLayerStack
extends VBoxContainer
## The layers of the level as a stack of slabs, the highest on top, each with its number.
## The layer the tools act on is shown in full and the others faint. A row picks its layer,
## hides or shows it, drags it up or down the stack and removes it; the + above and below
## the stack adds a layer at the top or at the bottom. It only asks: the editor's loop
## changes the level.

signal layer_picked(index: int)
## A new layer is asked for at [param index]: 0 is the bottom.
signal layer_added(index: int)
signal layer_removed(index: int)
signal layer_moved(from: int, to: int)
signal layer_hidden_changed(index: int, is_hidden: bool)
## The drag of a layer is over, whether or not it moved the layer.
signal drag_ended

## How strong the slab and the number of a layer that is not the active one are.
const FAINT_SLAB: float = 0.18
const FAINT_NUMBER: float = 0.6
const HIDDEN_NUMBER: float = 0.4
## How faded the other rows are while one is dragged.
const FADED: float = 0.5
const ROW_HEIGHT: float = 20.0
const SLAB_SIZE: Vector2 = Vector2(52.0, 26.0)
const PICK_WIDTH: float = 74.0
const NUMBER_GAP: float = 8.0
const ACTION_SIZE: Vector2 = Vector2(16.0, 20.0)
const ACTION_ICON: float = 11.0
const ADD_GAP: float = 9.0

var _count: int = 0
## What is shown, to leave the rows alone when nothing changed.
var _shown: Array = []
## The layer being dragged, or -1, and where the pointer was when it last moved a row.
var _dragged: int = -1
var _drag_y: float = 0.0


func _init() -> void:
	add_theme_constant_override(&"separation", 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if _dragged < 0:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	var button: InputEventMouseButton = event as InputEventMouseButton
	var is_held: bool = motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT != 0
	if not is_visible_in_tree() or (motion != null and not is_held):
		# The button was let go where the game could not see it, or the stack was put away.
		end_drag()
	elif motion != null:
		drag_to(motion.global_position.y)
		get_viewport().set_input_as_handled()
	elif button != null and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
		# The release goes on to the button under it, which is no longer held down.
		end_drag()


## Shows [param count] layers, [param active] the one the tools act on. [param hidden_layers]
## says which are hidden, by layer.
func show_layers(count: int, active: int, hidden_layers: Array[bool]) -> void:
	var asked: Array = [count, active, hidden_layers.duplicate(), _dragged]
	if asked == _shown:
		return
	_shown = asked
	_count = count
	LevelEditorWidgets.clear(self)
	add_child(_add_button(&"AddTop", "Add a layer on top", ADD_GAP, true))
	for index: int in range(count - 1, -1, -1):
		add_child(_row(index, index == active, hidden_layers[index]))
	add_child(_add_button(&"AddBottom", "Add a layer at the bottom", ADD_GAP + 2.0, false))


## Starts dragging the layer at [param index] from the height [param at_y] on the screen.
func start_drag(index: int, at_y: float) -> void:
	_dragged = index
	_drag_y = at_y
	_fade_rows()


## Follows the pointer to the height [param at_y]: the layer moves one place up or down the
## stack for every row the pointer crossed.
func drag_to(at_y: float) -> void:
	while _dragged >= 0 and _drag_y - at_y >= ROW_HEIGHT and _dragged < _count - 1:
		_drag_y -= ROW_HEIGHT
		_dragged += 1
		layer_moved.emit(_dragged - 1, _dragged)
	while _dragged >= 0 and at_y - _drag_y >= ROW_HEIGHT and _dragged > 0:
		_drag_y += ROW_HEIGHT
		_dragged -= 1
		layer_moved.emit(_dragged + 1, _dragged)
	_fade_rows()


## Ends the drag in progress, if there is one.
func end_drag() -> void:
	if _dragged < 0:
		return
	_dragged = -1
	_fade_rows()
	drag_ended.emit()


func is_dragging() -> bool:
	return _dragged >= 0


func _add_button(button_name: StringName, hint: String, gap: float, is_top: bool) -> Control:
	var holder := MarginContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side: float = (SLAB_SIZE.x - LevelEditorWidgets.MINI_SIZE) * 0.5
	holder.add_theme_constant_override(&"margin_left", roundi(side))
	holder.add_theme_constant_override(&"margin_bottom" if is_top else &"margin_top", roundi(gap))
	holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var button: LevelEditorButton = LevelEditorWidgets.round_button(
		LevelEditorIcons.PLUS, hint, LevelEditorWidgets.MINI_SIZE
	)
	button.name = button_name
	button.pressed.connect(func() -> void: layer_added.emit(_count if is_top else 0))
	holder.name = "%sHolder" % button_name
	holder.add_child(button)
	return holder


func _row(index: int, is_active: bool, is_hidden: bool) -> Control:
	var row: BoxContainer = LevelEditorWidgets.box(false, 0)
	row.name = "Layer%d" % index
	row.custom_minimum_size.y = ROW_HEIGHT
	var pick := BaseButton.new()
	pick.name = &"Pick"
	pick.tooltip_text = "Work on layer %d" % index
	pick.focus_mode = Control.FOCUS_NONE
	pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pick.custom_minimum_size = Vector2(PICK_WIDTH, ROW_HEIGHT)
	pick.draw.connect(_draw_pick.bind(pick, index, is_active, is_hidden))
	pick.pressed.connect(func() -> void: layer_picked.emit(index))
	row.add_child(pick)
	var eye: LevelEditorButton = _action(
		&"Eye",
		LevelEditorIcons.EYE_OFF if is_hidden else LevelEditorIcons.EYE,
		"Show layer" if is_hidden else "Hide layer"
	)
	eye.pressed.connect(func() -> void: layer_hidden_changed.emit(index, not is_hidden))
	row.add_child(eye)
	var drag: LevelEditorButton = _action(&"Drag", LevelEditorIcons.DRAG, "Drag to reorder")
	drag.mouse_default_cursor_shape = Control.CURSOR_VSIZE
	drag.disabled = _count <= 1
	drag.button_down.connect(
		func() -> void: start_drag(index, get_viewport().get_mouse_position().y)
	)
	row.add_child(drag)
	var remove: LevelEditorButton = _action(
		&"Remove", LevelEditorIcons.CLOSE, "Remove this layer and its tiles"
	)
	remove.disabled = _count <= 1
	remove.pressed.connect(func() -> void: layer_removed.emit(index))
	row.add_child(remove)
	return row


func _action(action_name: StringName, icon: StringName, hint: String) -> LevelEditorButton:
	var button: LevelEditorButton = LevelEditorWidgets.bare(icon, hint, ACTION_SIZE, ACTION_ICON)
	button.name = action_name
	return button


## The slab of a layer, a flat diamond, and its number beside it.
func _draw_pick(pick: BaseButton, index: int, is_active: bool, is_hidden: bool) -> void:
	var ink: Color = LevelEditorLook.ink_of(pick)
	var middle: float = pick.size.y * 0.5
	var half: Vector2 = SLAB_SIZE * 0.5
	var centre := Vector2(half.x, middle)
	var slab: PackedVector2Array = [
		centre + Vector2(0.0, -half.y),
		centre + Vector2(half.x, 0.0),
		centre + Vector2(0.0, half.y),
		centre + Vector2(-half.x, 0.0),
	]
	pick.draw_colored_polygon(slab, Color(ink, 1.0 if is_active else FAINT_SLAB))
	var strength: float = FAINT_NUMBER
	if is_hidden:
		strength = HIDDEN_NUMBER
	elif is_active:
		strength = 1.0
	var font: Font = pick.get_theme_default_font() if is_active else LevelEditorLook.medium_of(pick)
	var font_size: int = LevelEditorLook.HEADING_SIZE
	var baseline: float = roundf(
		middle + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	)
	pick.draw_string(
		font,
		Vector2(SLAB_SIZE.x + NUMBER_GAP, baseline),
		str(index),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		Color(ink, strength)
	)


func _fade_rows() -> void:
	for child: Node in get_children():
		var row: BoxContainer = child as BoxContainer
		if row != null:
			var is_other: bool = _dragged >= 0 and row.name != "Layer%d" % _dragged
			row.modulate.a = FADED if is_other else 1.0
