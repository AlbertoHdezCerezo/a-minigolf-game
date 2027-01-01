class_name StickerPrint
extends PaperPrint
## What is printed on a sticker at the end of a level: a picture and a word on a colour, with a
## white rim. FRONT-05, FRONT-06.

## What is free on each side of its picture and its word.
const _MARGIN: float = 10.0

## The translation key of its word.
@export var word: String
@export var icon: Texture2D
@export var color: Color = Color.WHITE:
	set(value):
		if value == color:
			return
		color = value
		if is_node_ready():
			(%Color as Panel).self_modulate = color
			refresh()


func _enter_tree() -> void:
	(%Paper as ColorRect).size = design_size
	(%Color as Panel).self_modulate = color
	(%Icon as TextureRect).texture = icon
	var label: FittedLabel = %Word
	var icon_room: float = (%Icon as Control).custom_minimum_size.x
	icon_room += (%Row as Control).get_theme_constant(&"separation")
	label.room = design_size.x - 2.0 * _MARGIN - icon_room
	label.write(word)
