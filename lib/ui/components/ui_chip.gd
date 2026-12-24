class_name UiChip
extends UiPanel
## A small label for a state or a count: saved or not, how many, which one. A tone shows as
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
	return UiThemeConfig.ink_in(self, UiThemeConfig.INK_MAIN) if is_filled else super()


func _border_color() -> Color:
	return _background_color() if is_filled else super()
