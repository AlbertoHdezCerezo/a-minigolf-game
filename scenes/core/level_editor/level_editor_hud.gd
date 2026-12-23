class_name LevelEditorHud
extends Control
## What the level editor draws over its view, laid out as its design shows on a screen 1280
## by 800: no panels, only outlined buttons and text over the sky. The biome and the layer
## stack are at the top left, the level's name at the top, undo, redo, save and play at the
## top right with the level's issues under Save, the tools in a column on the right with
## the picked tool's options beside it, and the grid, the phone frame and the zoom at the
## bottom left. It shows what it is told and asks for what the person clicks; the editor's
## loop decides what to do.

signal undo_requested
signal redo_requested
signal grid_toggled(is_shown: bool)
signal zoom_changed(zoom: float)

## How far the controls are from the sides of the screen, and the top bar from its top.
const MARGIN: float = 24.0
const TOP: float = 12.0
const BAR_GAP: int = 10

## The layers of the level: the editor's loop listens to what it asks.
var layer_stack: LevelEditorLayerStack
## The outline of the phone over the view.
var phone_frame: LevelEditorPhoneFrame
## The ink the controls are drawn in, and the colour of the sky behind them.
var ink: Color = LevelEditorLook.INK
var surface: Color = LevelEditorLook.GLASS_SURFACE

var _top_left: BoxContainer
var _top_right: BoxContainer
var _bottom_left: BoxContainer
var _undo: LevelEditorButton
var _redo: LevelEditorButton
var _status: Label
var _grid: LevelEditorButton
var _phone: LevelEditorButton
var _zoom: HSlider


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = LevelEditorLook.theme(ink, surface)
	phone_frame = LevelEditorPhoneFrame.new()
	phone_frame.name = &"PhoneFrame"
	phone_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(phone_frame)
	_add_top_left()
	_add_top_right()
	_add_bottom_left()


## Shows what undo and redo would do, and whether the level has changes not yet saved.
func show_history(history: LevelEditHistory) -> void:
	_undo.disabled = not history.can_undo()
	_redo.disabled = not history.can_redo()
	_undo.tooltip_text = _shortcut_hint("Undo", history.undo_label(), "Ctrl + Z")
	_redo.tooltip_text = _shortcut_hint("Redo", history.redo_label(), "Ctrl + Shift + Z")
	_status.text = "" if history.is_saved() else "Unsaved changes"


## Shows the zoom of the view on the slider, within the view's limits.
func show_zoom(zoom: float) -> void:
	_zoom.set_value_no_signal(zoom)


## Draws everything in the ink that reads on [param sky], the colour behind the controls,
## which is also the colour of what the ink fills.
func show_over(sky: Color) -> void:
	var wanted: Color = LevelEditorLook.ink_over(sky)
	if wanted == ink and sky == surface:
		return
	ink = wanted
	surface = sky
	theme = LevelEditorLook.theme(ink, surface)
	phone_frame.ink = ink


func _add_top_left() -> void:
	_top_left = _corner(&"TopLeft", Control.PRESET_TOP_LEFT, true, 12)
	_top_left.offset_top = MARGIN
	var holder := MarginContainer.new()
	holder.name = &"Layers"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_constant_override(&"margin_top", 8)
	layer_stack = LevelEditorLayerStack.new()
	layer_stack.name = &"LayerStack"
	holder.add_child(layer_stack)
	_top_left.add_child(holder)
	layer_stack.visibility_changed.connect(func() -> void: holder.visible = layer_stack.visible)


func _add_top_right() -> void:
	_top_right = _corner(&"TopRight", Control.PRESET_TOP_RIGHT, false, BAR_GAP)
	_top_right.custom_minimum_size.y = LevelEditorWidgets.BAR_SIZE
	_status = LevelEditorWidgets.note("")
	_status.name = &"Status"
	_top_right.add_child(_status)
	var space := Control.new()
	space.custom_minimum_size.x = 4.0
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_right.add_child(space)
	_undo = _bar_button(&"Undo", LevelEditorIcons.UNDO, "Undo (Ctrl + Z)", undo_requested)
	_redo = _bar_button(&"Redo", LevelEditorIcons.REDO, "Redo (Ctrl + Shift + Z)", redo_requested)


func _add_bottom_left() -> void:
	_bottom_left = _corner(&"BottomLeft", Control.PRESET_BOTTOM_LEFT, true, BAR_GAP)
	_bottom_left.offset_bottom = -MARGIN
	_grid = LevelEditorWidgets.round_button(LevelEditorIcons.GRID, "Show or hide the grid")
	_grid.name = &"Grid"
	_grid.toggle_mode = true
	_grid.button_pressed = true
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_grid.toggled.connect(func(is_on: bool) -> void: grid_toggled.emit(is_on))
	_bottom_left.add_child(_grid)
	var view: BoxContainer = LevelEditorWidgets.box(false, 14)
	view.name = &"View"
	_bottom_left.add_child(view)
	_phone = LevelEditorWidgets.round_button(
		LevelEditorIcons.PHONE, "Show or hide the phone preview"
	)
	_phone.name = &"Phone"
	_phone.toggle_mode = true
	_phone.button_pressed = true
	_phone.toggled.connect(func(is_on: bool) -> void: phone_frame.visible = is_on)
	view.add_child(_phone)
	var zoom: BoxContainer = LevelEditorWidgets.box(false, 8)
	zoom.name = &"ZoomRow"
	view.add_child(zoom)
	var icon_size := Vector2(20.0, 28.0)
	var out: LevelEditorButton = LevelEditorWidgets.bare(
		LevelEditorIcons.ZOOM_OUT, "Zoom out", icon_size, 16.0
	)
	out.name = &"ZoomOut"
	out.pressed.connect(func() -> void: zoom_changed.emit(_zoom.value / LevelEditorView.ZOOM_STEP))
	zoom.add_child(out)
	_zoom = LevelEditorWidgets.slider()
	_zoom.name = &"Zoom"
	_zoom.tooltip_text = "Zoom"
	_zoom.min_value = LevelEditorView.ZOOM_MIN
	_zoom.max_value = LevelEditorView.ZOOM_MAX
	_zoom.step = 0.01
	_zoom.value = 1.0
	_zoom.value_changed.connect(func(value: float) -> void: zoom_changed.emit(value))
	zoom.add_child(_zoom)
	var closer: LevelEditorButton = LevelEditorWidgets.bare(
		LevelEditorIcons.ZOOM_IN, "Zoom in", icon_size, 16.0
	)
	closer.name = &"ZoomIn"
	closer.pressed.connect(
		func() -> void: zoom_changed.emit(_zoom.value * LevelEditorView.ZOOM_STEP)
	)
	zoom.add_child(closer)


func _corner(
	corner_name: StringName, preset: Control.LayoutPreset, is_vertical: bool, gap: int
) -> BoxContainer:
	var corner: BoxContainer = LevelEditorWidgets.box(is_vertical, gap)
	corner.name = corner_name
	add_child(corner)
	corner.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, roundi(MARGIN))
	match preset:
		Control.PRESET_TOP_RIGHT, Control.PRESET_CENTER_RIGHT:
			corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_:
			pass
	match preset:
		Control.PRESET_BOTTOM_LEFT:
			corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_TOP_RIGHT, Control.PRESET_CENTER_TOP:
			corner.offset_bottom += TOP - corner.offset_top
			corner.offset_top = TOP
		_:
			pass
	return corner


func _bar_button(
	button_name: StringName, icon: StringName, hint: String, asked: Signal
) -> LevelEditorButton:
	var button: LevelEditorButton = LevelEditorWidgets.round_button(
		icon, hint, LevelEditorWidgets.BAR_SIZE, LevelEditorButton.Look.SURFACE
	)
	button.name = button_name
	button.pressed.connect(asked.emit)
	_top_right.add_child(button)
	return button


func _shortcut_hint(verb: String, what: String, shortcut: String) -> String:
	if what.is_empty():
		return "%s (%s)" % [verb, shortcut]
	return "%s: %s (%s)" % [verb, what.to_lower(), shortcut]
