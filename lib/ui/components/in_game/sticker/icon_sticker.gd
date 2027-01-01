class_name IconSticker
extends PaperSticker
## A small round sticker with an icon alone, such as the X that closes a page. A screen picks its
## tint and its icon, which stay once it is in the tree. FRONT-06, ARC-31.

const CONFIG: StickerConfig = preload("res://lib/ui/components/in_game/sticker/sticker.tres")

## Its colour.
@export var tint: StickerConfig.Tint = StickerConfig.Tint.DARK
## What is on it.
@export var icon: Texture2D


## It is shaped and drawn before the sheet and the print enter, as they take it from there.
func _enter_tree() -> void:
	if not is_node_ready():
		var measures: StickerLookConfig = CONFIG.round_icon
		measures.shape(self)
		measures.paint(%Rim as ColorRect, %Color as Panel, CONFIG.get_color(tint))
		_draw_icon(measures)
	super()


func _draw_icon(measures: StickerLookConfig) -> void:
	var drawing: TextureRect = %Icon
	drawing.texture = icon
	drawing.size = Vector2.ONE * measures.icon_size
	drawing.position = (measures.size - drawing.size) / 2.0
