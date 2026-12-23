class_name LevelEditorTileButton
extends Control
## One tile of the pencil's picker: a button with a small picture of the tile and, at its
## top right corner, a small star that makes the tile a favourite or not. The picture is a
## little faint until the pointer is over it; the picked tile is filled and ringed in the
## ink. The star only shows near the pointer, or when the tile is a favourite. It only
## asks: the picker's owner picks the tile and keeps the favourites.

## The tile was clicked.
signal picked
## The star was clicked.
signal favourite_toggled
## The pointer came over the tile, or left it: its name shows while it is there.
signal hover_changed(is_over: bool)

## The side of a tile in the list, and of its picture.
const SIDE: float = 48.0
const PICTURE_SIDE: float = 42.0
## The same for a tile among the favourites.
const SMALL_SIDE: float = 36.0
const SMALL_PICTURE_SIDE: float = 30.0
const RADIUS: float = 9.0
## How strong the picture is while the pointer is elsewhere.
const REST: float = 0.88
## How strong the ink is behind the picked tile.
const PICKED_FILL: float = 0.26
## How much smaller the tile is while it is held down.
const HELD_SCALE: float = 0.92
const STAR_SIDE: float = 16.0
const STAR_ICON_SIDE: float = 10.0
## How far the star sticks out of the tile's top right corner.
const STAR_OUTSIDE: float = 3.0
## How strong the star is while the pointer is over the tile, not over the star.
const STAR_NEAR: float = 0.75

## The tile's name, shown while the pointer is over it.
var tile_name: String = ""
## The picture of the tile, or null while it is not made yet.
var thumbnail: Texture2D:
	set(value):
		thumbnail = value
		button.queue_redraw()
## Whether this is the tile the pencil places.
var is_picked: bool = false:
	set(value):
		is_picked = value
		button.queue_redraw()
## Whether the tile is a favourite: its star is filled, and always shows.
var is_favourite: bool = false:
	set(value):
		is_favourite = value
		_refresh_star()

## The tile itself: a click picks it.
var button: BaseButton = BaseButton.new()
## The star, or null for a tile that has none.
var star: BaseButton

var _picture_side: float
var _is_over: bool = false
var _is_over_star: bool = false


## A tile [param side] across with a picture [param picture_side] across, with a star or,
## with [param has_star] false, without one.
func _init(side: float = SIDE, picture_side: float = PICTURE_SIDE, has_star: bool = true) -> void:
	_picture_side = picture_side
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.name = &"Tile"
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.draw.connect(_draw_tile)
	button.pressed.connect(picked.emit)
	button.mouse_entered.connect(_on_pointer.bind(false, true))
	button.mouse_exited.connect(_on_pointer.bind(false, false))
	add_child(button)
	if has_star:
		star = BaseButton.new()
		star.name = &"Star"
		star.focus_mode = Control.FOCUS_NONE
		star.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		star.size = Vector2.ONE * STAR_SIDE
		star.position = Vector2(side + STAR_OUTSIDE - STAR_SIDE, -STAR_OUTSIDE)
		star.draw.connect(_draw_star)
		star.pressed.connect(favourite_toggled.emit)
		star.mouse_entered.connect(_on_pointer.bind(true, true))
		star.mouse_exited.connect(_on_pointer.bind(true, false))
		add_child(star)
	_refresh_star()


## How strong the star is the way things are: 0 when it does not show.
func get_star_strength() -> float:
	if is_favourite or _is_over_star:
		return 1.0
	return STAR_NEAR if _is_over else 0.0


func _draw_tile() -> void:
	var ink: Color = LevelEditorLook.ink_of(self)
	var box := Rect2(Vector2.ZERO, button.size)
	if button.is_pressed():
		button.draw_set_transform(
			box.size * (1.0 - HELD_SCALE) * 0.5, 0.0, Vector2.ONE * HELD_SCALE
		)
	var fill: float = PICKED_FILL if is_picked else (LevelEditorLook.HOVER if _is_over else 0.0)
	if fill > 0.0:
		var back := StyleBoxFlat.new()
		back.bg_color = Color(ink, fill)
		back.set_corner_radius_all(roundi(RADIUS))
		back.anti_aliasing_size = 1.0
		button.draw_style_box(back, box)
	if is_picked:
		# The ring lies round the tile, not inside it.
		var half: float = LevelEditorLook.OUTLINE * 0.5
		var ring: PackedVector2Array = LevelEditorButton.rounded_outline(
			box.grow(half), RADIUS + half
		)
		ring.append(ring[0])
		button.draw_polyline(ring, ink, LevelEditorLook.OUTLINE, true)
	if thumbnail != null:
		var corner: Vector2 = ((box.size - Vector2.ONE * _picture_side) * 0.5).round()
		var strength: float = 1.0 if is_picked or _is_over else REST
		button.draw_texture_rect(
			thumbnail, Rect2(corner, Vector2.ONE * _picture_side), false, Color(1, 1, 1, strength)
		)


func _draw_star() -> void:
	var centre: Vector2 = star.size * 0.5
	star.draw_circle(centre, STAR_SIDE * 0.5, LevelEditorLook.surface_of(self), true, -1.0, true)
	var icon: Texture2D = LevelEditorIcons.texture(
		LevelEditorIcons.STAR if is_favourite else LevelEditorIcons.STAR_OFF
	)
	star.draw_texture_rect(
		icon,
		Rect2(centre - Vector2.ONE * STAR_ICON_SIDE * 0.5, Vector2.ONE * STAR_ICON_SIDE),
		false,
		LevelEditorLook.ink_of(self)
	)


func _refresh_star() -> void:
	if star != null:
		star.modulate.a = get_star_strength()
		star.queue_redraw()


func _on_pointer(is_star: bool, is_over: bool) -> void:
	if is_star:
		_is_over_star = is_over
	else:
		_is_over = is_over
		button.queue_redraw()
		hover_changed.emit(is_over)
	_refresh_star()
