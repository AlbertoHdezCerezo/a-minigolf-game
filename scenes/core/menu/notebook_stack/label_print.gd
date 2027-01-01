class_name LabelPrint
extends PaperPrint
## What is printed on a label, as the name of a game mode on its notebook or that of a level under
## its photo: one line on a colour, with a white rim. FRONT-01, FRONT-06.

## What is free on each side of its word.
const _MARGIN: float = 9.0

## The translation key of its word, or a name.
@export var word: String:
	set(value):
		word = value
		if is_node_ready():
			(%Word as FittedLabel).write(word)
			refresh()
@export var color: Color = Color.WHITE
## How big its letters are.
@export_range(8, 40, 1) var font_size: int = 15


func _enter_tree() -> void:
	var label: FittedLabel = %Word
	label.full_size = font_size
	label.room = design_size.x - 2.0 * _MARGIN
	label.write(word)
	(%Color as Panel).self_modulate = color
	(%Paper as ColorRect).size = design_size
