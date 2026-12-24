class_name UiTextField
extends MarginContainer
## A line to type in, with an underline and no box. With the focus, a heavier line in the
## main ink grows over the underline from its middle, and draws back without it. Enter
## keeps what was typed and lets go of the focus; Esc puts the text back; losing the
## focus keeps it, so what is being typed is never lost. A press on it gives it the
## focus, and a press anywhere else takes it away, with nothing to wire, but for a press
## on a control that goes with it, as a button that keeps or gives up. Text given from
## code is shown and says nothing. While it is typed in, the screen's shortcuts are its
## owner's to turn off: it asks [method is_typing]. ARC-21, ARC-11, PLAT-11.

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
## How heavy the line of the focus is, in widths of the underline.
@export_range(1.0, 4.0, 0.5) var focus_weight: float = 2.0
## How tall it is, as a step of the theme's control sizes.
@export var size_step: UiScalesConfig.ControlSize = UiScalesConfig.ControlSize.MD:
	set(value):
		size_step = value
		_show()

## The text when the focus came, to put back.
var _text_before: String = ""
## Whether the focus is being let go by Enter or Esc, which already said what happened.
var _is_settled: bool = false
var _press: UiPress = UiPress.new()
## How much of the focus line shows, from 0 to 1, and the tween that moves it.
var _focus: float = 0.0
var _focusing: Tween
## What the line is drawn in: nothing.
var _no_box := StyleBoxEmpty.new()

## The controls that go with it: a press on one leaves it the focus.
var _companions: Array[Control] = []

@onready var _line: LineEdit = %Line


func _init() -> void:
	add_child(_press, false, INTERNAL_MODE_BACK)


func _ready() -> void:
	_line.text = text
	_line.text_changed.connect(_on_line_text_changed)
	_line.text_submitted.connect(_on_line_text_submitted)
	_line.focus_entered.connect(_on_line_focus_entered)
	_line.focus_exited.connect(_on_line_focus_exited)
	_line.gui_input.connect(_on_line_gui_input)
	_press.lifted.connect(_on_press_lifted)
	_show()


## A press began somewhere: one that is not on it takes the focus away.
func _input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null or not touch.pressed or not _line.has_focus():
		return
	if _is_over(touch.position):
		return
	for companion: Control in _companions:
		if companion.is_visible_in_tree() and _is_on(companion, touch.position):
			return
	_line.release_focus()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show()


func _draw() -> void:
	var role: StringName = UiThemeConfig.INK_DANGER if is_refused else _underline_role()
	var width: float = UiThemeConfig.border_width_in(self)
	var middle: float = size.y - width / 2.0
	var ink: Color = UiThemeConfig.ink_in(self, role)
	draw_line(Vector2(0.0, middle), Vector2(size.x, middle), ink, width, true)
	if _focus <= 0.0:
		return
	var focus_role: StringName = UiThemeConfig.INK_DANGER if is_refused else UiThemeConfig.INK_MAIN
	var heavy: float = width * focus_weight
	var half: float = size.x / 2.0 * _focus
	var y: float = size.y - heavy / 2.0
	var focus_ink: Color = UiThemeConfig.ink_in(self, focus_role)
	draw_line(Vector2(size.x / 2.0 - half, y), Vector2(size.x / 2.0 + half, y), focus_ink, heavy)


## Returns the ink of its underline, one of the INK names, while its text is not refused.
func _underline_role() -> StringName:
	return UiThemeConfig.INK_MAIN


## Returns how much of the line of the focus shows, from 0 to 1.
func get_focus_shown() -> float:
	return _focus


## Whether the player is typing in it.
func is_typing() -> bool:
	return is_node_ready() and _line.has_focus()


## Gives it the focus, with all its text picked.
func start_typing() -> void:
	_line.grab_focus()
	_line.select_all()


## Has [param control] go with it, as a button that keeps what is typed or gives it up:
## a press on it leaves the line its focus.
func add_companion(control: Control) -> void:
	_companions.append(control)


## Keeps what is typed, as Enter does.
func keep() -> void:
	_on_line_text_submitted(_line.text)


## Puts the text back as it was and says so, as Esc does.
func give_up() -> void:
	text = _text_before
	_is_settled = true
	_line.release_focus()
	cancelled.emit()


## Whether [param screen_position] is on it.
func _is_over(screen_position: Vector2) -> bool:
	return _is_on(self, screen_position)


func _is_on(control: Control, screen_position: Vector2) -> bool:
	var to_control: Transform2D = control.get_global_transform_with_canvas().affine_inverse()
	return Rect2(Vector2.ZERO, control.size).has_point(to_control * screen_position)


## Grows the line of the focus, or draws it back, in the time of the theme.
func _show_focus(is_focused: bool) -> void:
	if _focusing != null:
		_focusing.kill()
	var target: float = 1.0 if is_focused else 0.0
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_NORMAL)
	if time <= 0.0:
		_set_focus(target)
		return
	_focusing = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_focusing.tween_method(_set_focus, _focus, target, time * absf(target - _focus))


func _set_focus(shown: float) -> void:
	_focus = shown
	queue_redraw()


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
	# The line has no box of its own, with the focus or without it.
	for box: StringName in [&"normal", &"focus", &"read_only"]:
		_line.add_theme_stylebox_override(box, _no_box)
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
	_show_focus(true)


func _on_line_focus_exited() -> void:
	_show_focus(false)
	if not _is_settled:
		submitted.emit(text)


func _on_line_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_line.accept_event()
		give_up()


## A finger that went down on it lifted: on it still, it is typed in, as after a click.
func _on_press_lifted(at: Vector2) -> void:
	if _is_over(at) and not _line.has_focus():
		start_typing()
