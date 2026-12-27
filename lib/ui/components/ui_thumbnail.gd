class_name UiThumbnail
extends UiPressable
## A picture that can be picked: a tile, a level, a biome. It is given its picture and
## never makes it. Its picture sits a little inside its box, with corners that follow its
## own, and is a little faint at rest. A large one can have its name under its picture,
## and a note under its name. Picked, it has a ring in the ink and a light fill. One that
## can be marked has a star in its corner, which shows while it is marked, filled, or
## under the pointer: a press on the star marks it, and is not a press on the picture.
## One that can be removed has a bin in that corner instead, always shown so a finger
## finds it: a press on it asks for the removal. ARC-21, ARC-11.

## The player marked it, or took the mark away.
signal marked(is_marked: bool)
## The player asked to remove it from where it is listed.
signal removed

## Its star, and its star while it is marked: filled, with nothing round it.
const STAR: Texture2D = preload("res://lib/ui/components/icons/star.svg")
const STAR_MARKED: Texture2D = preload("res://lib/ui/components/icons/star_filled.svg")

## Its picture.
@export var picture: Texture2D:
	set(value):
		picture = value
		_show()
## Its name, written under its picture: a large one, as a preview of a biome or a level,
## has one. Without it, it is its picture alone.
@export var title: String = "":
	set(value):
		title = value
		_show()
## A quieter line under its name: whose it is, what state it is in. With one, it is a
## card: its name and its note start at the left, under its picture.
@export var note: String = "":
	set(value):
		note = value
		_show()
## Whether it is the one picked in its list.
@export var is_picked: bool = false:
	set(value):
		is_picked = value
		is_on = value
## Whether it has a star to mark it with.
@export var can_be_marked: bool = false:
	set(value):
		can_be_marked = value
		_show()
## Whether it has a bin to remove it with, in place of a star.
@export var can_be_removed: bool = false:
	set(value):
		can_be_removed = value
		_show()
## Whether it is marked.
@export var is_marked: bool = false:
	set(value):
		is_marked = value
		_show()

## How solid its fill, in the colour of a hover, is while it is picked.
@export_range(0.0, 1.0, 0.01) var picked_fill: float = 0.26:
	set(value):
		picked_fill = value
		_show()
## How solid its picture is at rest: it is whole when picked or under the pointer.
@export_range(0.0, 1.0, 0.01) var rest_strength: float = 0.88:
	set(value):
		rest_strength = value
		_show()

@onready var _picture: UiPicture = %Picture
@onready var _title: Label = %Title
@onready var _note: Label = %Note
@onready var _star: UiIconButton = %Star
@onready var _bin: UiIconButton = %Bin


func _ready() -> void:
	super()
	_star.pressed.connect(_on_star_pressed)
	_bin.pressed.connect(removed.emit)
	hovered.connect(_show.unbind(1))
	_star.hovered.connect(_show.unbind(1))


func _show() -> void:
	super()
	if not is_node_ready():
		return
	_picture.texture = picture
	_title.text = title
	_title.visible = not title.is_empty()
	_title.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER if note.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	)
	_note.text = note
	_note.visible = not note.is_empty()
	_note.add_theme_color_override(UiThemeConfig.FONT_COLOR, _ink(UiThemeConfig.INK_QUIET))
	_title.add_theme_color_override(UiThemeConfig.FONT_COLOR, _ink(UiThemeConfig.INK_MAIN))
	_picture.self_modulate.a = 1.0 if is_on else lerpf(rest_strength, 1.0, _light)
	_star.icon = STAR_MARKED if is_marked else STAR
	_star.visible = (
		can_be_marked and not can_be_removed and (is_marked or _is_hovered or _star.is_lit())
	)
	_bin.visible = can_be_removed


## A picked picture keeps its own colours: it has a light fill and a ring in the ink.
func _background_color() -> Color:
	var hover: Color = _ink(UiThemeConfig.INK_HOVER)
	return Color(hover, picked_fill if is_on else hover.a * _light)


## No outline at rest, so the ring of the picked one stands out.
func _border_color() -> Color:
	var ink: Color = _ink(UiThemeConfig.INK_MAIN)
	return ink if is_on else Color(ink, 0.0)


func _on_star_pressed() -> void:
	is_marked = not is_marked
	marked.emit(is_marked)
