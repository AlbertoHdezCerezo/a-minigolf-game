class_name StripPhoto
extends Node3D
## A photo on the strip of Single Hole, with a flag when its level is new. One of a level still
## locked is dark. Its node stays where the strip is: its sheets move along it. FRONT-04, MODE-04.

## Where the flag stands from the middle of the photo, across it and down, and how thick it is.
const _FLAG_PLACE: Vector2 = Vector2(-50.0, -41.0)
const _FLAG_THICKNESS: float = 1.5
## How high the photo and the flag lie over the strip.
const _PHOTO_LIFT: float = 0.3
const _FLAG_LIFT: float = 0.6

@onready var _photo: PaperSheet = %Photo
@onready var _flag_edge: PaperSheet = %FlagEdge
@onready var _flag: PaperSheet = %Flag


## Prints [param printed] on its flag.
func print_flag(printed: PaperPrint) -> void:
	for sheet: PaperSheet in [_flag_edge, _flag]:
		sheet.printed = printed
		sheet.refresh()


## Shows [param picture], or an empty photo with null.
func show_picture(picture: Texture2D) -> void:
	if picture != _photo.picture:
		_photo.picture = picture
		_photo.refresh()


## Shows how the player stands with [param listing], with [param veil] over it while it is locked.
func show_level(listing: LevelListing, veil: Color) -> void:
	var over: Vector4 = Vector4(veil.r, veil.g, veil.b, 0.0 if listing.is_open() else veil.a)
	_photo.set_parameter(&"veil", over)
	var side: Color = _flag.side_color
	_flag_edge.set_parameter(&"veil", Vector4(side.r, side.g, side.b, 1.0))
	var is_new: bool = listing.state == LevelListing.State.NEW
	_flag.visible = is_new
	_flag_edge.visible = is_new


## Lies [param down] pixels down the strip from its middle.
func place_at(down: float) -> void:
	var flag: Vector2 = _FLAG_PLACE + Vector2(0.0, down)
	_photo.set_parameter(&"strip_place", Vector3(0.0, down, _PHOTO_LIFT))
	_flag_edge.set_parameter(&"strip_place", Vector3(flag.x, flag.y, _FLAG_LIFT))
	_flag.set_parameter(&"strip_place", Vector3(flag.x, flag.y, _FLAG_LIFT + _FLAG_THICKNESS))
