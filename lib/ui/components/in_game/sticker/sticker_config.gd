class_name StickerConfig
extends EditableConfig
## Every look and every colour of the stickers, so all of them match. A screen picks from these and
## never makes its own: a new one is added here, for all. The library keeps its own,
## `sticker.tres`. A sticker takes its look once, so an edit shows when a screen is next made.
## FRONT-06, ART-01, CODE-04.

## The looks of a LabelSticker.
enum LabelLook { LARGE, MEDIUM, SMALL, COMPACT }
## The colours. DARK is for icons: the ink of a word does not read on it.
enum Tint { YELLOW, GREEN, PINK, WHITE, DARK, BLUE }

@export_group("Label stickers")
@export var large: StickerLookConfig
@export var medium: StickerLookConfig
@export var small: StickerLookConfig
@export var compact: StickerLookConfig

@export_group("Icon stickers")
@export var round_icon: StickerLookConfig
## One stuck flat on the paper, which is no button.
@export var stuck_icon: StickerLookConfig
## The same with a word on it.
@export var stuck_word: StickerLookConfig

@export_group("Tints")
@export var yellow: Color
@export var green: Color
@export var pink: Color
@export var blue: Color
@export var white: Color
@export var dark: Color


## Returns the look [param look] of a LabelSticker.
func get_label_look(look: LabelLook) -> StickerLookConfig:
	match look:
		LabelLook.LARGE:
			return large
		LabelLook.MEDIUM:
			return medium
		LabelLook.SMALL:
			return small
		_:
			return compact


## Returns the colour of [param tint].
func get_color(tint: Tint) -> Color:
	match tint:
		Tint.YELLOW:
			return yellow
		Tint.GREEN:
			return green
		Tint.PINK:
			return pink
		Tint.BLUE:
			return blue
		Tint.WHITE:
			return white
		_:
			return dark
