class_name LevelEditorHud
extends Control
## What the level editor draws over its view: no panels, only pills and text over the sky.
## The layer stack is at the top left, undo and redo at the top right, the tools in a column
## on the right with the picked tool's options beside them, and the grid, the phone frame
## and the zoom at the bottom left. It shows what it is told and asks for what
## the person clicks; the editor's loop decides what to do.

signal undo_requested
signal redo_requested
signal close_requested
signal grid_toggled(is_shown: bool)
## The tool at [param index] of the tools shown was picked.
signal tool_picked(index: int)
signal zoom_changed(zoom: float)

const MARGIN: float = 16.0
const ZOOM_SLIDER_WIDTH: float = 140.0
## The ink that reads on a light sky, in place of white.
const DARK_INK: Color = Color(0.16, 0.17, 0.24)
## How light a sky is before the ink turns dark.
const LIGHT_SKY: float = 0.62

## The layers of the level: the editor's loop listens to what it asks.
var layer_stack: LevelEditorLayerStack
## The outline of the phone over the view.
var phone_frame: LevelEditorPhoneFrame
## What is drawn flat over the view: the cursor and the marked cells.
var overlay: LevelEditorOverlay
## The column the picked tool's options go in, to the left of the tools.
var options: BoxContainer

var _top_left: BoxContainer
var _top_right: BoxContainer
var _bottom_left: BoxContainer
var _right: BoxContainer
var _tools: BoxContainer
var _undo: Button
var _redo: Button
var _status: Label
var _grid: Button
var _phone: Button
var _zoom: HSlider


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_frame = LevelEditorPhoneFrame.new()
	phone_frame.name = &"PhoneFrame"
	phone_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(phone_frame)
	overlay = LevelEditorOverlay.new()
	overlay.name = &"Overlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	_top_left = _corner(&"TopLeft", Control.PRESET_TOP_LEFT, true)
	layer_stack = LevelEditorLayerStack.new()
	layer_stack.name = &"LayerStack"
	_top_left.add_child(layer_stack)
	_top_right = _corner(&"TopRight", Control.PRESET_TOP_RIGHT, false)
	_status = LevelEditorWidgets.label("", true)
	_status.name = &"Status"
	_top_right.add_child(_status)
	_undo = _button(_top_right, &"Undo", "Undo", "Undo (Ctrl+Z)", undo_requested)
	_redo = _button(_top_right, &"Redo", "Redo", "Redo (Ctrl+Shift+Z)", redo_requested)
	_button(_top_right, &"Close", "Game", "Back to the game (Esc)", close_requested)
	_bottom_left = _corner(&"BottomLeft", Control.PRESET_BOTTOM_LEFT, false)
	_grid = LevelEditorWidgets.toggle("Grid", "Show or hide the grid")
	_grid.name = &"Grid"
	_grid.button_pressed = true
	_grid.toggled.connect(func(is_on: bool) -> void: grid_toggled.emit(is_on))
	_bottom_left.add_child(_grid)
	_phone = LevelEditorWidgets.toggle("Phone", "Show or hide the phone frame")
	_phone.name = &"Phone"
	_phone.button_pressed = true
	_phone.toggled.connect(func(is_on: bool) -> void: phone_frame.visible = is_on)
	_bottom_left.add_child(_phone)
	_add_zoom()
	_right = _corner(&"Right", Control.PRESET_CENTER_RIGHT, false)
	_right.grow_vertical = Control.GROW_DIRECTION_BOTH
	_right.alignment = BoxContainer.ALIGNMENT_END
	options = LevelEditorWidgets.box(true)
	options.name = &"Options"
	options.alignment = BoxContainer.ALIGNMENT_CENTER
	_right.add_child(options)
	_tools = LevelEditorWidgets.box(true)
	_tools.name = &"Tools"
	_tools.alignment = BoxContainer.ALIGNMENT_CENTER
	_right.add_child(_tools)


## Shows what undo and redo would do, and whether the level has changes not yet saved.
func show_history(history: LevelEditHistory) -> void:
	_undo.disabled = not history.can_undo()
	_redo.disabled = not history.can_redo()
	_undo.tooltip_text = _shortcut_hint("Undo", history.undo_label(), "Ctrl+Z")
	_redo.tooltip_text = _shortcut_hint("Redo", history.redo_label(), "Ctrl+Shift+Z")
	_status.text = "" if history.is_saved() else "Not saved"


## Shows one button per tool, by its label and its hint, with the one at [param active]
## down.
func show_tools(labels: PackedStringArray, hints: PackedStringArray, active: int) -> void:
	for child: Node in _tools.get_children():
		_tools.remove_child(child)
		child.queue_free()
	var title: Label = LevelEditorWidgets.label("Tools", true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tools.add_child(title)
	for index: int in labels.size():
		var button: Button = LevelEditorWidgets.toggle(labels[index], hints[index])
		button.name = labels[index]
		button.set_pressed_no_signal(index == active)
		button.pressed.connect(func() -> void: tool_picked.emit(index))
		_tools.add_child(button)


## Empties the column of the picked tool's options, for another tool to fill.
func clear_options() -> void:
	for child: Node in options.get_children():
		options.remove_child(child)
		child.queue_free()


## Shows the zoom of the view on the slider, within the view's limits.
func show_zoom(zoom: float) -> void:
	_zoom.set_value_no_signal(zoom)


## Draws everything in the ink that reads on [param sky], the colour behind the controls.
func show_over(sky: Color) -> void:
	modulate = DARK_INK if sky.get_luminance() > LIGHT_SKY else Color.WHITE


## Hides every control, or shows them again: a play-test has the screen to itself.
func set_controls_visible(is_shown: bool) -> void:
	for child: Node in get_children():
		if child is Control and child != phone_frame and child != overlay:
			var control: Control = child
			control.visible = is_shown


func _add_zoom() -> void:
	var out: Button = LevelEditorWidgets.pill("-", "Zoom out")
	out.name = &"ZoomOut"
	out.pressed.connect(func() -> void: zoom_changed.emit(_zoom.value / LevelEditorView.ZOOM_STEP))
	_bottom_left.add_child(out)
	_zoom = HSlider.new()
	_zoom.name = &"Zoom"
	_zoom.min_value = LevelEditorView.ZOOM_MIN
	_zoom.max_value = LevelEditorView.ZOOM_MAX
	_zoom.step = 0.01
	_zoom.value = 1.0
	_zoom.focus_mode = Control.FOCUS_NONE
	_zoom.custom_minimum_size = Vector2(ZOOM_SLIDER_WIDTH, LevelEditorWidgets.HEIGHT)
	_zoom.value_changed.connect(func(value: float) -> void: zoom_changed.emit(value))
	_bottom_left.add_child(_zoom)
	var closer: Button = LevelEditorWidgets.pill("+", "Zoom in")
	closer.name = &"ZoomIn"
	closer.pressed.connect(
		func() -> void: zoom_changed.emit(_zoom.value * LevelEditorView.ZOOM_STEP)
	)
	_bottom_left.add_child(closer)


func _corner(
	corner_name: StringName, preset: Control.LayoutPreset, is_vertical: bool
) -> BoxContainer:
	var corner: BoxContainer = LevelEditorWidgets.box(is_vertical)
	corner.name = corner_name
	add_child(corner)
	corner.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, roundi(MARGIN))
	match preset:
		Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_RIGHT:
			corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_:
			pass
	match preset:
		Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT:
			corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_:
			pass
	return corner


func _button(
	parent: Control, button_name: StringName, text: String, hint: String, asked: Signal
) -> Button:
	var button: Button = LevelEditorWidgets.pill(text, hint)
	button.name = button_name
	button.pressed.connect(asked.emit)
	parent.add_child(button)
	return button


func _shortcut_hint(verb: String, what: String, shortcut: String) -> String:
	if what.is_empty():
		return "%s (%s)" % [verb, shortcut]
	return "%s: %s (%s)" % [verb, what.to_lower(), shortcut]
