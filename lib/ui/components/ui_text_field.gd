class_name UiTextField
extends MarginContainer
## A line to type in, with an underline and no box. Enter keeps what was typed and lets go
## of the focus; Esc puts the text back; losing the focus keeps it, so what is being typed
## is never lost. A press on it gives it the focus, and a press anywhere else takes it
## away: both come through the DragInputRouter its DraggableControl is given. Text given
## from code is shown and says nothing. While it is typed in, the screen's shortcuts are
## its owner's to turn off: it asks [method is_typing]. ARC-21, ARC-11, PLAT-11.

## The player kept what was typed.
signal submitted(text: String)
## The player gave up what was typed: the text is what it was.
signal cancelled
## The player typed: [param text] is what the line holds now.
signal text_edited(text: String)

## What it holds.
@export var text: String = "":
	set(value):
		text = value
		if is_node_ready() and _line.text != text:
			_line.text = text
		_show()
## What it shows while it holds nothing.
@export var placeholder: String = "":
	set(value):
		placeholder = value
		_show()
## The most letters it takes: 0 is any number.
@export_range(0, 256, 1) var max_length: int = 0:
	set(value):
		max_length = value
		_show()
## Whether what it holds was refused: its underline is in the danger colour. Why is said
## beside it, by its owner.
@export var is_refused: bool = false:
	set(value):
		is_refused = value
		_show()
## How tall it is, as a step of the theme's control sizes.
@export var size_step: UiScalesConfig.ControlSize = UiScalesConfig.ControlSize.MD:
	set(value):
		size_step = value
		_show()

## The text when the focus came, to put back.
var _text_before: String = ""
## Whether the focus is being let go by Enter or Esc, which already said what happened.
var _is_settled: bool = false

var _router: DragInputRouter

@onready var _line: LineEdit = %Line
@onready var _press: DraggableControl = %Press


func _ready() -> void:
	_line.text = text
	_line.text_changed.connect(_on_line_text_changed)
	_line.text_submitted.connect(_on_line_text_submitted)
	_line.focus_entered.connect(_on_line_focus_entered)
	_line.focus_exited.connect(_on_line_focus_exited)
	_line.gui_input.connect(_on_line_gui_input)
	_press.drag_ended.connect(_on_press_drag_ended)
	_press.router_changed.connect(_follow_router)
	_follow_router()
	_show()


func _exit_tree() -> void:
	_listen_to_router(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show()


func _draw() -> void:
	var role: StringName = UiThemeConfig.INK_DANGER if is_refused else _underline_role()
	var width: float = UiThemeConfig.border_width_in(self)
	var middle: float = size.y - width / 2.0
	var ink: Color = UiThemeConfig.ink_in(self, role)
	draw_line(Vector2(0.0, middle), Vector2(size.x, middle), ink, width, true)


## Returns the ink of its underline, one of the INK names, while its text is not refused.
func _underline_role() -> StringName:
	return UiThemeConfig.INK_MAIN


## Whether the player is typing in it.
func is_typing() -> bool:
	return is_node_ready() and _line.has_focus()


## Gives it the focus, with all its text picked.
func start_typing() -> void:
	_line.grab_focus()
	_line.select_all()


## Follows every press of the router its DraggableControl has now.
func _follow_router() -> void:
	_listen_to_router(false)
	_router = _press.router
	_listen_to_router(true)


func _listen_to_router(is_on: bool) -> void:
	if _router == null:
		return
	var started: Signal = _router.drag_started
	if is_on and not started.is_connected(_on_router_drag_started):
		started.connect(_on_router_drag_started)
	elif not is_on and started.is_connected(_on_router_drag_started):
		started.disconnect(_on_router_drag_started)


## Esc was pressed: puts the text back and says so.
func _cancel() -> void:
	text = _text_before
	_is_settled = true
	_line.release_focus()
	cancelled.emit()


func _show() -> void:
	if not is_node_ready():
		return
	custom_minimum_size.y = UiThemeConfig.control_height_in(self, size_step)
	if _line.placeholder_text != placeholder:
		_line.placeholder_text = placeholder
	# Giving the line its length again writes its text again, which sends the caret back
	# to the start while the player types.
	if _line.max_length != max_length:
		_line.max_length = max_length
	var ink: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_MAIN)
	var quiet: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_QUIET)
	var faint: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_FAINT)
	_line.begin_bulk_theme_override()
	_line.add_theme_color_override(&"font_color", ink)
	_line.add_theme_color_override(&"caret_color", ink)
	_line.add_theme_color_override(&"font_placeholder_color", quiet)
	_line.add_theme_color_override(&"selection_color", faint)
	_line.end_bulk_theme_override()
	queue_redraw()


func _on_line_text_changed(typed: String) -> void:
	text = typed
	text_edited.emit(typed)


func _on_line_text_submitted(typed: String) -> void:
	text = typed
	_is_settled = true
	_line.release_focus()
	submitted.emit(typed)


func _on_line_focus_entered() -> void:
	_text_before = text
	_is_settled = false


func _on_line_focus_exited() -> void:
	if not _is_settled:
		submitted.emit(text)


func _on_line_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_line.accept_event()
		_cancel()


## A press began somewhere: one that is not on it takes the focus away.
func _on_router_drag_started(drag: DragData) -> void:
	var on_screen: Rect2 = get_global_transform_with_canvas() * Rect2(Vector2.ZERO, size)
	if _line.has_focus() and not on_screen.has_point(drag.start_position):
		_line.release_focus()


## A finger lifted on it: it is typed in, as after a click.
func _on_press_drag_ended(drag: DragData) -> void:
	if _press.is_over(drag.position) and not _line.has_focus():
		start_typing()
