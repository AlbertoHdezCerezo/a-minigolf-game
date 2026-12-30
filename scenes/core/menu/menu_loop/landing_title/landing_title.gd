class_name LandingTitle
extends Control
## The title of the game: its letters in one ink, with a ball and a pennant that keep their own
## colours. FRONT-01, ART-01.

## What the letters are drawn in.
var ink: Color:
	set(value):
		ink = value
		_letters.modulate = value

@onready var _letters: TextureRect = %Letters
