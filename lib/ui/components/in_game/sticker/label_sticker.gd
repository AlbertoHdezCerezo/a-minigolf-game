class_name LabelSticker
extends PaperSticker
## A sticker with a word on it, and an icon before it, after it or both: the button of what is made
## of paper. A screen picks its look and its tint and writes it; how it is made comes with the look.
## Only its word can change once it is in the tree.
## FRONT-06, ARC-31.

const CONFIG: StickerConfig = preload("res://lib/ui/components/in_game/sticker/sticker.tres")

## What is free on each side of its icons and its word.
const _MARGIN: float = 9.0

## Its shape, its letters and its relief.
@export var look: StickerConfig.LabelLook = StickerConfig.LabelLook.LARGE
## Its colour.
@export var tint: StickerConfig.Tint = StickerConfig.Tint.YELLOW
## The translation key of its word, or a name.
@export var word: String:
	set(value):
		if value == word:
			return
		word = value
		if is_node_ready():
			_word.write(word)
			printed.refresh()
## The icons before and after its word, if any.
@export var leading_icon: Texture2D
@export var trailing_icon: Texture2D

@onready var _word: FittedLabel = %Word


## It is shaped and drawn before the sheet and the print enter, as they take it from there.
func _enter_tree() -> void:
	if not is_node_ready():
		var measures: StickerLookConfig = CONFIG.get_label_look(look)
		measures.shape(self)
		measures.paint(%Rim as ColorRect, %Color as Panel, CONFIG.get_color(tint))
		_lay_out_row(measures)
		_write_word(measures)
		_draw_icon(%LeadingIcon as TextureRect, leading_icon, measures)
		_draw_icon(%TrailingIcon as TextureRect, trailing_icon, measures)
	super()


func _lay_out_row(measures: StickerLookConfig) -> void:
	var row: HBoxContainer = %Row
	row.add_theme_constant_override(&"separation", roundi(measures.icon_gap))
	# The room it loses on one side moves its middle by half of that.
	row.offset_left = maxf(2.0 * measures.shift, 0.0)
	row.offset_right = minf(2.0 * measures.shift, 0.0)


func _write_word(measures: StickerLookConfig) -> void:
	var label: FittedLabel = %Word
	label.full_size = measures.font_size
	label.room = measures.size.x - 2.0 * _MARGIN - absf(2.0 * measures.shift)
	for icon: Texture2D in [leading_icon, trailing_icon]:
		if icon != null:
			label.room -= measures.icon_size + measures.icon_gap
	label.write(word)
	label.add_theme_font_override(&"font", measures.font)
	label.add_theme_color_override(&"font_color", measures.ink)
	# Alone it fills the row, so it lies in the very middle and not on the nearest whole pixel.
	var is_alone: bool = leading_icon == null and trailing_icon == null
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_alone else Control.SIZE_FILL


func _draw_icon(place: TextureRect, icon: Texture2D, measures: StickerLookConfig) -> void:
	place.visible = icon != null
	place.texture = icon
	place.custom_minimum_size = Vector2.ONE * measures.icon_size
