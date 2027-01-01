class_name LanguagePlace
extends StickerPlace
## The place of one language in a LanguagePicker: its name, printed pale on the paper and written on
## the sticker that goes over it. FRONT-09, PLAT-12.

## Its code, one of [constant PlayerSettings.LANGUAGES].
@export var language: StringName
## The translation key of its name, which is the same in every language.
@export var title: String
## The colour of its sticker.
@export var tint: StickerConfig.Tint = StickerConfig.Tint.YELLOW


## Its prints are drawn as they enter, so they are filled in before.
func _enter_tree() -> void:
	super()
	if is_node_ready():
		return
	var look: StickerLookConfig = _look()
	look.paint(%Rim as ColorRect, %Color as Panel, IconSticker.CONFIG.get_color(tint))
	for label: Label in [%PrintedTitle as Label, %Title as Label]:
		label.text = title
		label.add_theme_font_override(&"font", look.font)
		label.add_theme_font_size_override(&"font_size", look.font_size)
	(%Title as Label).add_theme_color_override(&"font_color", look.ink)


func _look() -> StickerLookConfig:
	return IconSticker.CONFIG.stuck_word
