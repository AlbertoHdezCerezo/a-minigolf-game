class_name UiSteps
extends Control
## The steps of something done in order, and which one is now. A step done is a filled
## disc, the current one an outlined one, and those to come are faint. It shows and is not
## pressed. ARC-21.

## What each step asks for, in order.
@export var steps: PackedStringArray = []:
	set(value):
		steps = value
		_refresh()
## The step that is now, counted from 0.
@export var current: int = 0:
	set(value):
		current = value
		_refresh()
## The space between two steps.
@export_range(0, 48, 1, "suffix:px") var gap: int = 14:
	set(value):
		gap = value
		_refresh()
## The space between a step's number and its words.
@export_range(0, 24, 1, "suffix:px") var number_gap: int = 6:
	set(value):
		number_gap = value
		_refresh()
## How thick the outline of a number is.
@export_range(0.5, 4.0, 0.5, "suffix:px") var outline_width: float = 1.0:
	set(value):
		outline_width = value
		_refresh()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_refresh()


func _get_minimum_size() -> Vector2:
	var width: float = 0.0
	for index: int in steps.size():
		width += _step_width(index) + (gap if index > 0 else 0)
	return Vector2(width, _disc_size())


func _draw() -> void:
	var left: float = 0.0
	var radius: float = _disc_size() / 2.0
	var middle: float = size.y / 2.0
	for index: int in steps.size():
		var ink: Color = _ink(
			UiThemeConfig.INK_FAINT if index > current else UiThemeConfig.INK_MAIN
		)
		var centre := Vector2(left + radius, middle)
		var number_ink: Color = ink
		if index < current:
			draw_circle(centre, radius, ink)
			number_ink = _ink(UiThemeConfig.INK_INVERSE)
		else:
			var points: int = 32
			draw_arc(
				centre, radius - outline_width / 2.0, 0.0, TAU, points, ink, outline_width, true
			)
		_write(str(index + 1), UiThemeConfig.CAPTION, centre, number_ink, true)
		var words_ink: Color = _ink(
			UiThemeConfig.INK_QUIET if index > current else UiThemeConfig.INK_MAIN
		)
		var at := Vector2(left + radius * 2.0 + number_gap, middle)
		_write(steps[index], UiThemeConfig.BODY, at, words_ink, false)
		left += _step_width(index) + gap


func _refresh() -> void:
	update_minimum_size()
	queue_redraw()


func _disc_size() -> float:
	return UiThemeConfig.control_height_in(self, UiScalesConfig.ControlSize.SM)


func _step_width(index: int) -> float:
	var font: Font = get_theme_font(UiThemeConfig.FONT, UiThemeConfig.BODY)
	var font_size: int = get_theme_font_size(UiThemeConfig.FONT_SIZE, UiThemeConfig.BODY)
	var words: float = (
		font.get_string_size(steps[index], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	)
	return _disc_size() + number_gap + words


func _ink(role: StringName) -> Color:
	return UiThemeConfig.ink_in(self, role)


## Writes [param words] in the text role [param role] with its middle line at
## [param at]: from there on, or centred on it.
func _write(words: String, role: StringName, at: Vector2, ink: Color, is_centred: bool) -> void:
	var font: Font = get_theme_font(UiThemeConfig.FONT, role)
	var font_size: int = get_theme_font_size(UiThemeConfig.FONT_SIZE, role)
	var box: Vector2 = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var left: float = at.x - (box.x / 2.0 if is_centred else 0.0)
	var baseline: float = at.y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	draw_string(font, Vector2(left, baseline), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
