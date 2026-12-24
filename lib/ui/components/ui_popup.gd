class_name UiPopup
extends UiPanel
## What opens over the rest: a tip, a menu. It is filled with the ink, so it reads over
## whatever is behind it, and what is on it is written in the inverse ink. Its corners and
## padding are those of the popup surface. ARC-21.


func _init() -> void:
	super()
	theme_type_variation = UiThemeConfig.POPUP


func _background_color() -> Color:
	return UiThemeConfig.ink_in(self, UiThemeConfig.INK_MAIN)


func _border_color() -> Color:
	return _background_color()
