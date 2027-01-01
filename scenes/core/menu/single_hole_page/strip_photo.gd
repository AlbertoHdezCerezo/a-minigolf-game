class_name StripPhoto
extends Node3D
## A photo on the strip of Single Hole, with a sticker for how hard its level is, and a flag when
## it is new. One of a level still locked is dark, but its sticker is not. Its node stays where the
## strip is: its sheets move along it. FRONT-04, LVL-09, MODE-04.

const _LOOK: PaperLookConfig = preload("res://lib/paper/paper_look.tres")
## Where the stickers stand from the middle of the photo, across it and down.
const _FLAG_PLACE: Vector2 = Vector2(-50.0, -41.0)
const _DIFFICULTY_STICKER_PLACE: Vector2 = Vector2(-52.0, 44.4)
## How high the photo and the stickers lie over the strip, and how thick the stickers are.
const _PHOTO_LIFT: float = 0.3
const _STICKER_SHADOW_LIFT: float = 0.45
const _STICKER_LIFT: float = 0.6
const _STICKER_THICKNESS: float = 1.5
## How dark the shadow of a sticker is, as a share of every shadow, and from how high it falls. Both
## are low: these stickers are not pressed, so they hardly stand off the photo.
const _SHADOW_SHARE: float = 0.6
const _SHADOW_FALL: float = 0.8

## What is printed on the sticker of each difficulty, from 1 up.
var _difficulty_prints: Array[PaperPrint] = []

@onready var _photo: PaperSheet = %Photo
@onready var _difficulty_sticker_shadow: PaperSheet = %DifficultyStickerShadow
@onready var _difficulty_sticker_edge: PaperSheet = %DifficultyStickerEdge
@onready var _difficulty_sticker: PaperSheet = %DifficultySticker
@onready var _flag_shadow: PaperSheet = %FlagShadow
@onready var _flag_edge: PaperSheet = %FlagEdge
@onready var _flag: PaperSheet = %Flag


func _ready() -> void:
	_LOOK.changed.connect(_color_shadows)
	_color_shadows()


## Prints [param printed] on its flag.
func print_flag(printed: PaperPrint) -> void:
	_print_sticker(_flag, _flag_edge, _flag_shadow, printed)


## Has [param prints] for its difficulty sticker: one for each difficulty, from 1 up.
func print_difficulty_stickers(prints: Array[PaperPrint]) -> void:
	_difficulty_prints = prints


## Shows [param level_picture], or an empty photo with null.
func show_level_picture(level_picture: Texture2D) -> void:
	if level_picture != _photo.picture:
		_photo.picture = level_picture
		_photo.refresh()


## Shows how the player stands with [param listing], with [param veil] over it while it is locked.
func show_level(listing: LevelListing, veil: Color) -> void:
	var over: Vector4 = Vector4(veil.r, veil.g, veil.b, 0.0 if listing.is_open() else veil.a)
	_photo.set_parameter(&"veil", over)
	_print_sticker(
		_difficulty_sticker,
		_difficulty_sticker_edge,
		_difficulty_sticker_shadow,
		_difficulty_prints[listing.level.difficulty - 1]
	)
	var is_new: bool = listing.state == LevelListing.State.NEW
	_flag.visible = is_new
	_flag_edge.visible = is_new
	_flag_shadow.visible = is_new


## Lies [param down] pixels down the strip from its middle.
func place_at(down: float) -> void:
	_photo.set_parameter(&"strip_place", Vector3(0.0, down, _PHOTO_LIFT))
	_place_sticker(
		_difficulty_sticker,
		_difficulty_sticker_edge,
		_difficulty_sticker_shadow,
		_DIFFICULTY_STICKER_PLACE + Vector2(0.0, down)
	)
	_place_sticker(_flag, _flag_edge, _flag_shadow, _FLAG_PLACE + Vector2(0.0, down))


## Makes the shadows of its stickers look as every shadow does, only fainter.
func _color_shadows() -> void:
	for shadow: PaperSheet in [_difficulty_sticker_shadow, _flag_shadow]:
		shadow.set_parameter(&"veil", _covering(_LOOK.shadow_color))
		shadow.set_parameter(&"shown", _LOOK.shadow_strength * _SHADOW_SHARE)
		shadow.set_parameter(&"shadow_lift", _SHADOW_FALL)


## Prints [param printed] on [param face], and its shape on [param edge], in the colour of its side,
## and on [param shadow].
func _print_sticker(
	face: PaperSheet, edge: PaperSheet, shadow: PaperSheet, printed: PaperPrint
) -> void:
	for sheet: PaperSheet in [shadow, edge, face]:
		if sheet.printed != printed:
			sheet.printed = printed
			sheet.refresh()
	edge.set_parameter(&"veil", _covering(face.side_color))


func _place_sticker(face: PaperSheet, edge: PaperSheet, shadow: PaperSheet, at: Vector2) -> void:
	shadow.set_parameter(&"strip_place", Vector3(at.x, at.y, _STICKER_SHADOW_LIFT))
	edge.set_parameter(&"strip_place", Vector3(at.x, at.y, _STICKER_LIFT))
	face.set_parameter(&"strip_place", Vector3(at.x, at.y, _STICKER_LIFT + _STICKER_THICKNESS))


## Returns the veil that hides all of a picture but its shape under [param color].
func _covering(color: Color) -> Vector4:
	return Vector4(color.r, color.g, color.b, 1.0)
