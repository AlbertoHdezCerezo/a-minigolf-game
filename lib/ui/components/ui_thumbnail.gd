class_name UiThumbnail
extends UiPressable
## A picture that can be picked: a tile, a level, a biome. It is given its picture and
## never makes it. Its picture sits a little inside its outline, which is faint at rest and
## a ring in the ink when it is picked. One that can be marked has a star in its corner,
## which shows while it is marked or under the pointer: a press on the star marks it, and
## is not a press on the picture. ARC-21, ARC-11.

## The player marked it, or took the mark away.
signal marked(is_marked: bool)

## Its picture.
@export var picture: Texture2D:
	set(value):
		picture = value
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
## Whether it is marked.
@export var is_marked: bool = false:
	set(value):
		is_marked = value
		_show()

@onready var _picture: TextureRect = %Picture
@onready var _star: UiIconButton = %Star


func _ready() -> void:
	super()
	_star.pressed.connect(_on_star_pressed)
	hovered.connect(_show.unbind(1))
	_star.hovered.connect(_show.unbind(1))


func _show() -> void:
	super()
	if not is_node_ready():
		return
	_picture.texture = picture
	_star.is_on = is_marked
	_star.visible = can_be_marked and (is_marked or _is_hovered or _star.is_lit())


## A picked picture keeps its own colours: only its ring is in the ink.
func _background_color() -> Color:
	var hover: Color = _ink(UiThemeConfig.INK_HOVER)
	return Color(hover, hover.a * _light)


func _border_color() -> Color:
	if is_on:
		return _ink(UiThemeConfig.INK_MAIN)
	# Faint at rest, whatever the surface's border, so the ring of the picked one stands out.
	return _ink(UiThemeConfig.INK_FAINT).lerp(_ink(UiThemeConfig.INK_MAIN), _light)


func _on_star_pressed() -> void:
	is_marked = not is_marked
	marked.emit(is_marked)
