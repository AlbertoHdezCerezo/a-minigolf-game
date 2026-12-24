class_name UiChip
extends UiPanel
## A small label for a state or a count: saved or not, how many, which one. Words on a
## faint fill of the inverse ink, with no outline, so it reads over a picture. A tone shows as
## a dot beside its words, never as the colour of the words, so colour alone never carries
## the meaning. It is not pressed: a chip that opens something is a small UiButton. ARC-21.

## What its dot says.
enum Tone { PLAIN, POSITIVE, DANGER }

## Its words.
@export var text: String = "":
	set(value):
		text = value
		_show()
## What its dot says. Plain, it has no dot.
@export var tone: Tone = Tone.PLAIN:
	set(value):
		tone = value
		_show()
## Whether it is filled with the ink and written in the inverse ink.
@export var is_filled: bool = false:
	set(value):
		is_filled = value
		_show()

## How solid its fill is while it is not filled with the ink.
@export_range(0.0, 1.0, 0.01) var fill_strength: float = 0.33:
	set(value):
		fill_strength = value
		_show()

@onready var _content: HBoxContainer = %Content
@onready var _dot: Control = %Dot
@onready var _label: Label = %Text


func _ready() -> void:
	super()
	_dot.item_rect_changed.connect(queue_redraw)


func _draw() -> void:
	super()
	if not _dot.visible:
		return
	var role: StringName = (
		UiThemeConfig.INK_POSITIVE if tone == Tone.POSITIVE else UiThemeConfig.INK_DANGER
	)
	var centre: Vector2 = _content.position + _dot.position + _dot.size / 2.0
	draw_circle(centre, minf(_dot.size.x, _dot.size.y) / 2.0, UiThemeConfig.ink_in(self, role))


func _show() -> void:
	super()
	if not is_node_ready():
		return
	custom_minimum_size.y = UiThemeConfig.control_height_in(self, UiScalesConfig.ControlSize.SM)
	var role: StringName = UiThemeConfig.INK_INVERSE if is_filled else UiThemeConfig.INK_MAIN
	_label.text = text
	_label.add_theme_color_override(UiThemeConfig.FONT_COLOR, UiThemeConfig.ink_in(self, role))
	_dot.visible = tone != Tone.PLAIN


func _background_color() -> Color:
	if is_filled:
		return UiThemeConfig.ink_in(self, UiThemeConfig.INK_MAIN)
	return Color(UiThemeConfig.ink_in(self, UiThemeConfig.INK_INVERSE), fill_strength)


func _border_color() -> Color:
	return Color(_background_color(), 0.0)
