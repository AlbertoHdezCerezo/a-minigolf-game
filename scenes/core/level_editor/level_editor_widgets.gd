@abstract class_name LevelEditorWidgets
## The few kinds of control the level editor draws over the sky: pills and round buttons with
## no panel behind them, and plain text. One place for how they look.

const INK: Color = Color.WHITE
const FILL: Color = Color(1.0, 1.0, 1.0, 0.16)
const FILL_HOVER: Color = Color(1.0, 1.0, 1.0, 0.3)
const FILL_ON: Color = Color(1.0, 1.0, 1.0, 0.92)
const INK_ON: Color = Color(0.16, 0.17, 0.24)
const FONT_SIZE: int = 15
const SMALL_FONT_SIZE: int = 12
const HEIGHT: float = 34.0
const SMALL_HEIGHT: float = 26.0
const GAP: int = 8


## A pill with [param text] on it. [param hint] shows when the pointer rests on it.
static func pill(text: String, hint: String = "", is_small: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = hint
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var height: float = SMALL_HEIGHT if is_small else HEIGHT
	button.custom_minimum_size = Vector2(height, height)
	button.add_theme_font_size_override(&"font_size", SMALL_FONT_SIZE if is_small else FONT_SIZE)
	button.add_theme_stylebox_override(&"normal", _box(FILL, height))
	button.add_theme_stylebox_override(&"hover", _box(FILL_HOVER, height))
	button.add_theme_stylebox_override(&"pressed", _box(FILL_ON, height))
	button.add_theme_stylebox_override(&"hover_pressed", _box(FILL_ON, height))
	button.add_theme_stylebox_override(&"disabled", _box(Color(FILL, 0.06), height))
	button.add_theme_color_override(&"font_color", INK)
	button.add_theme_color_override(&"font_hover_color", INK)
	button.add_theme_color_override(&"font_pressed_color", INK_ON)
	button.add_theme_color_override(&"font_hover_pressed_color", INK_ON)
	button.add_theme_color_override(&"font_disabled_color", Color(INK, 0.35))
	return button


## A pill that stays down when it is on.
static func toggle(text: String, hint: String = "", is_small: bool = false) -> Button:
	var button: Button = pill(text, hint, is_small)
	button.toggle_mode = true
	return button


## Plain text over the sky.
static func label(text: String, is_small: bool = false) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override(&"font_size", SMALL_FONT_SIZE if is_small else FONT_SIZE)
	made.add_theme_color_override(&"font_color", INK)
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return made


## A row or a column that keeps its controls a gap apart.
static func box(is_vertical: bool, gap: int = GAP) -> BoxContainer:
	var made: BoxContainer = VBoxContainer.new() if is_vertical else HBoxContainer.new()
	made.add_theme_constant_override(&"separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func _box(fill: Color, height: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(roundi(height * 0.5))
	style.content_margin_left = height * 0.4
	style.content_margin_right = height * 0.4
	style.anti_aliasing_size = 1.0
	return style
