class_name StripPhoto
extends Node3D
## A photo on the strip of Single Hole, with a sticker for how hard its level is, and a flag when
## it is new. One of a level still locked is dark, but its sticker is not. Its node stays where the
## strip is: its sheets move along it. FRONT-04, LVL-09, MODE-04.

## Where the stickers stand from the middle of the photo, across it and down.
const _FLAG_PLACE: Vector2 = Vector2(-50.0, -41.0)
const _DIFFICULTY_STICKER_PLACE: Vector2 = Vector2(-52.0, 44.4)
## How high the photo and the stickers lie over the strip, and how thick the stickers are.
const _PHOTO_LIFT: float = 0.3
const _STICKER_LIFT: float = 0.6
const _STICKER_THICKNESS: float = 1.5

## What is printed on the sticker of each difficulty, from 1 up.
var _difficulty_prints: Array[PaperPrint] = []

@onready var _photo: PaperSheet = %Photo
@onready var _difficulty_sticker_edge: PaperSheet = %DifficultyStickerEdge
@onready var _difficulty_sticker: PaperSheet = %DifficultySticker
@onready var _flag_edge: PaperSheet = %FlagEdge
@onready var _flag: PaperSheet = %Flag


## Prints [param printed] on its flag.
func print_flag(printed: PaperPrint) -> void:
	_print_sticker(_flag, _flag_edge, printed)


## Has [param prints] for its difficulty sticker: one for each difficulty, from 1 up.
func print_difficulty_stickers(prints: Array[PaperPrint]) -> void:
	_difficulty_prints = prints


## Shows [param picture], or an empty photo with null.
func show_picture(picture: Texture2D) -> void:
	if picture != _photo.picture:
		_photo.picture = picture
		_photo.refresh()


## Shows how the player stands with [param listing], with [param veil] over it while it is locked.
func show_level(listing: LevelListing, veil: Color) -> void:
	var over: Vector4 = Vector4(veil.r, veil.g, veil.b, 0.0 if listing.is_open() else veil.a)
	_photo.set_parameter(&"veil", over)
	_print_sticker(
		_difficulty_sticker,
		_difficulty_sticker_edge,
		_difficulty_prints[listing.level.difficulty - 1]
	)
	var is_new: bool = listing.state == LevelListing.State.NEW
	_flag.visible = is_new
	_flag_edge.visible = is_new


## Lies [param down] pixels down the strip from its middle.
func place_at(down: float) -> void:
	_photo.set_parameter(&"strip_place", Vector3(0.0, down, _PHOTO_LIFT))
	_place_sticker(
		_difficulty_sticker,
		_difficulty_sticker_edge,
		_DIFFICULTY_STICKER_PLACE + Vector2(0.0, down)
	)
	_place_sticker(_flag, _flag_edge, _FLAG_PLACE + Vector2(0.0, down))


## Prints [param printed] on [param face], and its shape in the colour of its side on [param edge].
func _print_sticker(face: PaperSheet, edge: PaperSheet, printed: PaperPrint) -> void:
	for sheet: PaperSheet in [edge, face]:
		if sheet.printed != printed:
			sheet.printed = printed
			sheet.refresh()
	var side: Color = face.side_color
	edge.set_parameter(&"veil", Vector4(side.r, side.g, side.b, 1.0))


func _place_sticker(face: PaperSheet, edge: PaperSheet, at: Vector2) -> void:
	edge.set_parameter(&"strip_place", Vector3(at.x, at.y, _STICKER_LIFT))
	face.set_parameter(&"strip_place", Vector3(at.x, at.y, _STICKER_LIFT + _STICKER_THICKNESS))
