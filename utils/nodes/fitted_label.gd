class_name FittedLabel
extends Label
## Words that get closer together, and then smaller, when a line of them is too long for its room,
## as in a language with longer words. It fits itself when it is ready and when the language
## changes. Once it is ready its words change with [method write], not with its text, which would
## keep the size of the words before. PLAT-12.

## Letters never stand closer than this, in its own pixels, unless their font has them closer.
const _CLOSEST: int = 1

## How large its letters are when there is room, and how small they get at most.
@export_range(1, 200, 1) var full_size: int = 16
@export_range(1, 200, 1) var smallest_size: int = 8
## How wide its words can be, in its own pixels.
@export_range(1.0, 2000.0, 0.5, "or_greater") var room: float = 100.0

## The font it has when there is room.
@onready var _full_font: Font = get_theme_font(&"font")


func _ready() -> void:
	fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		fit()


## Says [param words], or what they are the translation key of, as large as they fit.
func write(words: String) -> void:
	text = words
	if is_node_ready():
		fit()


## Makes its letters as large and as far apart as its words fit, up to [member full_size].
func fit() -> void:
	var font: Font = _full_font
	if font is FontVariation and _width_in(font, full_size) > room:
		font = _closer(font as FontVariation)
	var letters: int = full_size
	while letters > smallest_size and _width_in(font, letters) > room:
		letters -= 1
	add_theme_font_override(&"font", font)
	add_theme_font_size_override(&"font_size", letters)


## Returns [param font] with its letters as far apart as the words fit at their full size, or as
## close as they get.
func _closer(font: FontVariation) -> FontVariation:
	var closer: FontVariation = font.duplicate()
	while closer.spacing_glyph > _CLOSEST and _width_in(closer, full_size) > room:
		closer.spacing_glyph -= 1
	return closer


func _width_in(font: Font, letters: int) -> float:
	var shown: String = atr(text)
	if uppercase:
		shown = shown.to_upper()
	return font.get_multiline_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters).x
