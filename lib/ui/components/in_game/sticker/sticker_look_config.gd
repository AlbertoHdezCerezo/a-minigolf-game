class_name StickerLookConfig
extends EditableConfig
## One look of a sticker: its shape, what is printed on it and how it stands off the paper. They
## are picked by name in a LabelSticker or an IconSticker, and kept together in a StickerConfig.
## Lengths are design pixels. FRONT-06, CODE-04.

@export_group("Shape")
@export var size: Vector2 = Vector2(120.0, 56.0)
## The radius of its corners. Half its height makes it round.
@export_range(0.0, 100.0, 0.5) var corner_radius: float = 16.0
## How wide the rim round its colour is, its colour, and the radius of the corners inside it.
@export_range(0.0, 20.0, 1.0) var rim: float = 4.0
@export var rim_color: Color = Color.WHITE
@export_range(0.0, 100.0, 0.5) var inner_radius: float = 12.0

@export_group("Print")
## The letters of its word. One without a word needs none.
@export var font: Font
@export_range(8, 40, 1) var font_size: int = 15
@export var ink: Color = Color.BLACK
## How large its icons are, and how far from the word, if it has one.
@export_range(0.0, 100.0, 1.0) var icon_size: float = 24.0
@export_range(0.0, 40.0, 1.0) var icon_gap: float = 8.0
## How far right of the middle a word and its icons stand, where the middle looks off.
@export_range(-20.0, 20.0, 0.25) var shift: float = 0.0

@export_group("Relief")
## How high its corner stands and how glossy it is, as shares of those of every sticker in the
## PaperLookConfig.
@export_range(0.0, 2.0, 0.05) var peel_height: float = 1.0
@export_range(0.0, 3.0, 0.05) var gloss: float = 1.0
## How thick it is, as a share of them.
@export_range(0.05, 2.0, 0.05) var thickness: float = 1.0


## Gives [param sticker], and its print, its shape and its relief. How high the sticker peels and
## its gloss are shares of those of the look, as no two peel the same. Called once, before it enters
## the tree.
func shape(sticker: PaperSticker) -> void:
	sticker.size = size
	sticker.corner_radius = corner_radius
	sticker.printed.design_size = Vector2i(size)
	sticker.height_share *= peel_height
	sticker.gloss_share *= gloss
	sticker.thickness_share *= thickness


## Paints the print of a sticker: [param rim_paper] all over it, and in it [param inside] in
## [param color], with its round corners.
func paint(rim_paper: ColorRect, inside: Panel, color: Color) -> void:
	rim_paper.size = size
	rim_paper.color = rim_color
	inside.position = Vector2.ONE * rim
	inside.size = size - Vector2.ONE * 2.0 * rim
	inside.self_modulate = color
	# Each sticker has a box of its own: its scene keeps it local.
	(inside.get_theme_stylebox(&"panel") as StyleBoxFlat).set_corner_radius_all(
		roundi(inner_radius)
	)
