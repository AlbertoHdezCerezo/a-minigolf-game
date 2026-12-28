class_name LabelPrint
extends PaperPrint
## What is printed on the label of a notebook: the name of its game mode on a colour, with a
## white rim. FRONT-01, FRONT-06.

## The translation key of its word.
@export var word: String
@export var color: Color = Color.WHITE


func _enter_tree() -> void:
	(%Word as Label).text = word
	(%Color as Panel).self_modulate = color
	(%Paper as ColorRect).size = design_size
