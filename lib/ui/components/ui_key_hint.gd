class_name UiKeyHint
extends UiPanel
## The key that does something, shown in a hint or inside a button: a key cap, or quiet
## words when it is not boxed. It shows and never listens: its owner lights it while its
## key is held. On a device with no keyboard it is
## hidden. ARC-21, PLAT-11.

## The key, as it is written on a keyboard.
@export var key: String = "":
	set(value):
		key = value
		_show()
## Whether it is drawn as a key cap, with an outline and room around its words. It decides
## the panel's has_padding.
@export var is_boxed: bool = true:
	set(value):
		is_boxed = value
		has_padding = is_boxed
## Whether it sits on a fill of the ink, and is written in the inverse ink.
@export var is_inverse: bool = false:
	set(value):
		is_inverse = value
		_show()

## Whether its key is held: it is then filled with the ink and written in the inverse ink.
@export var is_lit: bool = false:
	set(value):
		is_lit = value
		_show()

@onready var _label: Label = %Key


func _ready() -> void:
	has_padding = is_boxed
	super()


func _show() -> void:
	super()
	if not is_node_ready():
		return
	_label.text = key
	_label.add_theme_color_override(UiThemeConfig.FONT_COLOR, _content_color())
	visible = not key.is_empty() and UiThemeConfig.has_keyboard_in(self)


func _border_color() -> Color:
	if not is_boxed:
		return Color.TRANSPARENT
	if is_lit:
		return UiThemeConfig.ink_in(self, UiThemeConfig.INK_MAIN)
	var role: StringName = UiThemeConfig.INK_INVERSE if is_inverse else UiThemeConfig.INK_FAINT
	return UiThemeConfig.ink_in(self, role)


func _background_color() -> Color:
	return Color(_border_color(), 1.0 if is_lit else 0.0)


func _content_color() -> Color:
	var is_on_ink: bool = is_inverse or (is_lit and is_boxed)
	var role: StringName = UiThemeConfig.INK_INVERSE if is_on_ink else UiThemeConfig.INK_QUIET
	if is_lit and not is_boxed:
		role = UiThemeConfig.INK_MAIN
	return UiThemeConfig.ink_in(self, role)
