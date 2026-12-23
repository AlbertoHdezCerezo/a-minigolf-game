class_name LevelEditorTilePill
extends LevelEditorButton
## A pill of the pencil's tile picker. It looks and behaves as every button of the editor
## does, but the picker is tight: its pills have their own room at each side and between
## their parts, and their words can be a size between two whole ones (11.5). Its outline
## is always in the ink.

## How much larger than asked a size between two whole ones is drawn, and then shrunk: a
## font only has whole sizes.
const FINE_SCALE: float = 2.0

## The room left of the icon or the words, and right of them.
var padding_left: float = 9.0:
	set(value):
		padding_left = value
		_changed()
var padding_right: float = 11.0:
	set(value):
		padding_right = value
		_changed()

## The room between the icon, the words and the key hint.
var gap: float = 5.0:
	set(value):
		gap = value
		_changed()

## The size of the words: a whole size, or one between two.
var type_size: float = LevelEditorLook.CONTROL_SIZE:
	set(value):
		type_size = value
		_changed()


func _get_minimum_size() -> Vector2:
	if is_round():
		return super()
	var width: float = padding_left + padding_right
	var parts: int = 0
	if icon != null:
		width += icon_size
		parts += 1
	if not text.is_empty():
		width += width_of(get_theme_default_font(), text)
		parts += 1
	if not key_hint.is_empty():
		width += width_of(LevelEditorLook.medium_of(self), key_hint)
		parts += 1
	return Vector2(ceilf(width + gap * maxi(parts - 1, 0)), height)


## How wide [param words] are in [param font] at the pill's size of type.
func width_of(font: Font, words: String) -> float:
	var drawn: int = roundi(type_size * _scale())
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, drawn).x / _scale()


func _draw_content(color: Color) -> void:
	if is_round():
		super(color)
		return
	var middle: float = size.y * 0.5
	var font: Font = get_theme_default_font()
	var drawn: int = roundi(type_size * _scale())
	var x: float = padding_left
	if icon != null:
		var corner := Vector2(x, roundf(middle - icon_size * 0.5))
		draw_texture_rect(icon, Rect2(corner, Vector2.ONE * icon_size), false, color)
		x += icon_size + gap
	var baseline: float = roundf(
		middle + (font.get_ascent(drawn) - font.get_descent(drawn)) * 0.5 / _scale()
	)
	if not text.is_empty():
		_draw_words(font, Vector2(x, baseline), text, color)
		x += width_of(font, text) + gap
	if not key_hint.is_empty():
		_draw_words(
			LevelEditorLook.medium_of(self),
			Vector2(x, baseline),
			key_hint,
			Color(color, color.a * LevelEditorLook.HINT)
		)


## The outline stays in the ink, whatever fills the pill: Erase is red inside an ink line.
func _draw_outline(box: Rect2, radius: float, color: Color) -> void:
	super(box, radius, Color(LevelEditorLook.ink_of(self), color.a))


## How much the words are drawn larger and shrunk: nothing for a whole size.
func _scale() -> float:
	return 1.0 if is_equal_approx(type_size, roundf(type_size)) else FINE_SCALE


func _draw_words(font: Font, at: Vector2, words: String, color: Color) -> void:
	var drawn: int = roundi(type_size * _scale())
	draw_set_transform(at, 0.0, Vector2.ONE / _scale())
	draw_string(font, Vector2.ZERO, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, drawn, color)
	draw_set_transform(Vector2.ZERO)
