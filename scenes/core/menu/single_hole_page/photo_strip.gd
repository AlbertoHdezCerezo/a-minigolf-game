class_name PhotoStrip
extends Node3D
## The strip of photos of Single Hole: one paper, bent over a wide roll, with a photo for each
## level. It shows where it is told to stand. FRONT-04, FRONT-06.

const _PHOTO: PackedScene = preload("res://scenes/core/menu/single_hole_page/strip_photo.tscn")
## Photos further than this from the middle are out of sight.
const _IN_SIGHT: float = 700.0
## How thick the paper is.
const _THICKNESS: float = 3.0
const _HINT_LIFT: float = 0.3
## The box the engine draws it by: the shaders bend it out of its own.
const _BOUNDS := AABB(Vector3(-100.0, -800.0, -400.0), Vector3(200.0, 1600.0, 500.0))

var _photos: Array[StripPhoto] = []

@onready var _shadow: PaperShadow = %StripShadow
@onready var _underside: PaperSheet = %Underside
@onready var _paper: PaperSheet = %Paper
@onready var _hint: PaperSheet = %Hint
## What is printed on every flag.
@onready var _flag_print: PaperPrint = %NewFlagPrint
@onready var _photo_place: Node3D = %Photos


func _ready() -> void:
	_underside.set_parameter(&"strip_place", Vector3(0.0, 0.0, -_THICKNESS))
	_widen_bounds()


## Shows a photo for each of [param levels], empty until it is given its picture.
func show_levels(levels: Array[LevelListing], config: SingleHolePageConfig) -> void:
	while _photos.size() > levels.size():
		var old: StripPhoto = _photos.pop_back()
		_photo_place.remove_child(old)
		old.queue_free()
	while _photos.size() < levels.size():
		var photo: StripPhoto = _PHOTO.instantiate()
		_photo_place.add_child(photo)
		photo.print_flag(_flag_print)
		_photos.append(photo)
	for index: int in levels.size():
		_photos[index].show_level(levels[index], config.veil)
	_widen_bounds()
	var stage := get_viewport() as PaperStage
	if stage:
		stage.order_pieces()


## Shows [param picture] on the photo at [param index]; null leaves it empty.
func show_picture(index: int, picture: Texture2D) -> void:
	_photos[index].show_picture(picture)


## Stands with the photo at [param index] in the middle, [param pitch] pixels from the next.
func stand_at(index: float, pitch: float) -> void:
	_paper.set_parameter(&"strip_pulled", index * pitch)
	_hint.set_parameter(&"strip_place", Vector3(0.0, -(1.0 + index) * pitch, _HINT_LIFT))
	for photo: int in _photos.size():
		var down: float = (photo - index) * pitch
		_photos[photo].visible = absf(down) < _IN_SIGHT
		if _photos[photo].visible:
			_photos[photo].place_at(down)


## Moves its shadow by [param offset]: as the strip leans it slides the other way.
func slide_shadow(offset: Vector2) -> void:
	_shadow.position = Vector3(offset.x, offset.y, 0.0)


func _widen_bounds() -> void:
	for piece: Node in find_children("*", "MeshInstance3D", true, false):
		(piece as MeshInstance3D).custom_aabb = _BOUNDS
