class_name LevelNote
extends Node3D
## The note of a level in Single Hole, a page torn from a notebook, with a sticker to play it. Its
## origin is the middle of its right edge, which stays behind the strip. FRONT-04, FRONT-06.

## The sticker was pressed.
signal play_pressed

## How much of it shows, from 0 to 1.
var shown: float = 1.0:
	set(value):
		shown = value
		_shadow.fade = value
		_paper.set_parameter(&"shown", value)
		_play.shown = value

## The face of the sticker, which hangs over the foot of the note.
var _hanging: PaperSheet

@onready var _shadow: PaperShadow = %NoteShadow
@onready var _paper: PaperSheet = %NotePaper
@onready var _print: LevelNotePrint = %LevelNotePrint
@onready var _play: PaperSticker = %Play


func _ready() -> void:
	_hanging = _shadow.hanging
	_play.pressed.connect(play_pressed.emit)


## Is the note of [param listing].
func show_level(listing: LevelListing) -> void:
	_print.show_level(listing)
	_play.visible = listing.is_open()
	_shadow.hanging = _hanging if _play.visible else null
	_shadow.refresh()


## Whether its sticker can be pressed.
func set_ready(is_ready: bool) -> void:
	_play.is_enabled = is_ready


## Returns how wide it is.
func get_width() -> float:
	return _paper.size.x


## Hides what of it lies past [param plane] of the stage.
func hide_past(plane: Plane) -> void:
	_shadow.hide_past(plane)
	_paper.hide_past(plane)
	_play.hide_past(plane)
