class_name UiKeyHint
extends UiPanel
## A key cap: the key that does something, shown in a hint or inside a button. It shows and
## never listens. On a device with no keyboard it is hidden. ARC-21, PLAT-11.

## The key, as it is written on a keyboard.
@export var key: String = "":
	set(value):
		key = value
		_show()
## Whether it sits on a fill of the ink, and is written in the inverse ink.
@export var is_inverse: bool = false:
	set(value):
		is_inverse = value
		_show()

@onready var _label: Label = %Key


func _show() -> void:
	super()
	if not is_node_ready():
		return
	_label.text = key
	_label.add_theme_color_override(UiThemeConfig.FONT_COLOR, _content_color())
	visible = not key.is_empty() and UiThemeConfig.has_keyboard_in(self)


func _border_color() -> Color:
	var role: StringName = UiThemeConfig.INK_INVERSE if is_inverse else UiThemeConfig.INK_FAINT
	return UiThemeConfig.ink_in(self, role)


func _background_color() -> Color:
	return Color(_border_color(), 0.0)


func _content_color() -> Color:
	var role: StringName = UiThemeConfig.INK_INVERSE if is_inverse else UiThemeConfig.INK_QUIET
	return UiThemeConfig.ink_in(self, role)
