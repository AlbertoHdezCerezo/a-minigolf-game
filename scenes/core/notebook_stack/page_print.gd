class_name PagePrint
extends PaperPrint
## What is printed on the page of every game mode: dotted paper, the mode's name and a few words
## about it. FRONT-02.

## The translation keys of its title and of its words.
@export var title: String
@export var about: String
## How wide the lines of its words are, in design pixels.
@export var about_width: float = 330.0


func _enter_tree() -> void:
	(%Title as Label).text = title
	(%About as Label).text = about
	(%About as Label).size.x = about_width
