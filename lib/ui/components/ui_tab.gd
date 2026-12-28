class_name UiTab
extends UiPressable
## One of a row of tabs over a line: a name, a dot before it when there is something to
## know of what it opens, as changes not saved, and a cross that asks to close it. The
## picked one is filled with the solid ink, round at the top and square on the line, with
## its name and cross in the ink that reads on it; the others are written in the quiet
## ink, with no body. Under the pointer or a finger one that is not picked is lit in the
## same shape, and a press does not fill it as it fills a button. Its cross shows while it
## is picked or under the pointer, and takes no press otherwise. A long name is cut.
## ARC-21, ARC-11.

## The person asked to close it.
signal close_requested

## Its name, shown as it is given: a key is not translated.
@export var title: String = "":
	set(value):
		title = value
		_show()
## Whether it is the one picked in its row.
@export var is_picked: bool = false:
	set(value):
		is_picked = value
		is_on = value
## Whether it has a dot before its name.
@export var has_dot: bool = false:
	set(value):
		has_dot = value
		_show()
## What its cross does, in a few words, for a tip.
@export var close_hint: String = "":
	set(value):
		close_hint = value
		_show()
## How wide its name can be before it is cut.
@export_range(16.0, 480.0, 1.0, "suffix:px") var max_title_width: float = 140.0:
	set(value):
		max_title_width = value
		_show()
## How round its top corners are.
@export_range(0.0, 16.0, 0.5, "suffix:px") var corner_radius: float = 6.0:
	set(value):
		corner_radius = value
		_show()

@onready var _content: HBoxContainer = %Content
@onready var _dot: Control = %Dot
@onready var _title: Label = %Title
@onready var _close: UiIconButton = %Close


func _ready() -> void:
	super()
	_close.pressed.connect(close_requested.emit)
	_close.hovered.connect(_show.unbind(1))
	_dot.item_rect_changed.connect(queue_redraw)


func _draw() -> void:
	super()
	if _dot.visible:
		var centre: Vector2 = _content.position + _dot.position + _dot.size / 2.0
		var danger: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_DANGER)
		draw_circle(centre, minf(_dot.size.x, _dot.size.y) / 2.0, danger)


## Returns its cross.
func get_close() -> UiIconButton:
	return _close


func _show() -> void:
	super()
	if not is_node_ready():
		return
	custom_minimum_size.y = UiThemeConfig.control_height_in(self, UiScalesConfig.ControlSize.MD)
	# Lit, it has the shape of a tab: round at the top and square on its line.
	_box.set_corner_radius_all(0)
	_box.corner_radius_top_left = roundi(corner_radius)
	_box.corner_radius_top_right = roundi(corner_radius)
	_title.text = title
	var font: Font = _title.get_theme_font(UiThemeConfig.FONT)
	var font_size: int = _title.get_theme_font_size(UiThemeConfig.FONT_SIZE)
	var wide: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	_title.custom_minimum_size.x = minf(ceilf(wide), max_title_width)
	var rest: StringName = UiThemeConfig.INK_MAIN if is_picked else UiThemeConfig.INK_QUIET
	_title.add_theme_color_override(UiThemeConfig.FONT_COLOR, get_content_color(rest))
	_dot.visible = has_dot
	var shows_close: bool = is_picked or is_lit() or _close.is_lit()
	_close.hint = close_hint
	# On the body of the picked tab its cross is drawn in the ink that reads there.
	_close.on_ink = get_fill()
	if _close.is_disabled == shows_close:
		_close.is_disabled = not shows_close
	_close.modulate.a = 1.0 if shows_close else 0.0
