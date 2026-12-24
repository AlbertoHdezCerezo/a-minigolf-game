class_name UiFormRow
extends Container
## A row of a form: a label in front and, behind it, the controls put in it as its
## children. Under them it shows a note, or the problem with what the controls hold, which
## its owner gives it: a row checks nothing itself. A problem has a dot in the danger
## colour before its words, and marks the controls that can show they were refused.
## ARC-21.

## The property a control has when it can show that what it holds was refused.
const IS_REFUSED: StringName = &"is_refused"

## What the setting is.
@export var label: String = "":
	set(value):
		label = value
		_refresh()
## A few words of help under the controls.
@export var note: String = "":
	set(value):
		note = value
		_refresh()
## What is wrong with what the controls hold, shown in place of the note. None, and
## nothing is wrong.
@export var problem: String = "":
	set(value):
		problem = value
		_refresh()
## How wide its label is. Its form sets it, so every row's is the same.
@export_range(0.0, 400.0, 1.0, "suffix:px") var label_width: float = 96.0:
	set(value):
		label_width = value
		_refresh()
## The space between its label, its controls and its note.
@export_range(0, 32, 1, "suffix:px") var gap: int = 8:
	set(value):
		gap = value
		_refresh()
## How wide the dot of a problem is.
@export_range(2.0, 16.0, 1.0, "suffix:px") var dot_size: float = 6.0:
	set(value):
		dot_size = value
		_refresh()

@onready var _label: Label = %Label
@onready var _note: Label = %Note


func _ready() -> void:
	_refresh()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_SORT_CHILDREN:
			_place()
		NOTIFICATION_THEME_CHANGED:
			_refresh()
		_:
			pass


func _get_minimum_size() -> Vector2:
	if not is_node_ready():
		return Vector2.ZERO
	var width: float = label_width
	for control: Control in get_controls():
		width += gap + control.get_combined_minimum_size().x
	var height: float = _line_height()
	if _note.visible:
		height += _note.get_combined_minimum_size().y
	return Vector2(width, height)


func _draw() -> void:
	if problem.is_empty():
		return
	var centre := Vector2(label_width + gap + dot_size / 2.0, _note.position.y + _note.size.y / 2.0)
	draw_circle(centre, dot_size / 2.0, UiThemeConfig.ink_in(self, UiThemeConfig.INK_DANGER))


## Returns the controls put in it, in order: its children but its own label and note.
func get_controls() -> Array[Control]:
	var controls: Array[Control] = []
	for child: Node in get_children():
		var control: Control = child as Control
		if control != null and control != _label and control != _note and control.visible:
			controls.append(control)
	return controls


func _refresh() -> void:
	if not is_node_ready():
		return
	_label.text = label
	var quiet: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_QUIET)
	_label.add_theme_color_override(UiThemeConfig.FONT_COLOR, quiet)
	_note.text = note if problem.is_empty() else problem
	_note.visible = not _note.text.is_empty()
	for control: Control in get_controls():
		if IS_REFUSED in control:
			control.set(IS_REFUSED, not problem.is_empty())
	update_minimum_size()
	queue_sort()
	queue_redraw()


func _line_height() -> float:
	var height: float = _label.get_combined_minimum_size().y
	for control: Control in get_controls():
		height = maxf(height, control.get_combined_minimum_size().y)
	return height


## Puts the label in front, the controls after it and the note under them. The last
## control that asks to be wider takes the room that is left.
func _place() -> void:
	var line: float = _line_height()
	fit_child_in_rect(_label, Rect2(0.0, 0.0, label_width, line))
	var controls: Array[Control] = get_controls()
	var spare: float = size.x - _get_minimum_size().x
	var widest: Control = null
	for control: Control in controls:
		if control.size_flags_horizontal & SIZE_EXPAND:
			widest = control
	var left: float = label_width + gap
	for control: Control in controls:
		var least: Vector2 = control.get_combined_minimum_size()
		var width: float = least.x + (maxf(spare, 0.0) if control == widest else 0.0)
		var top: float = (line - least.y) / 2.0
		fit_child_in_rect(control, Rect2(left, top, width, least.y))
		left += width + gap
	if _note.visible:
		var note_left: float = label_width + gap
		if not problem.is_empty():
			note_left += dot_size + gap / 2.0
		var room: float = maxf(size.x - note_left, 0.0)
		fit_child_in_rect(_note, Rect2(note_left, line, room, _note.get_combined_minimum_size().y))
	queue_redraw()
