class_name UiPicture
extends Control
## A picture with the round corners of the UI: of a tile, a palette, a level. It is given
## its picture and never makes it. It shows the picture whole, in the middle of its box, or
## fills its box with it and leaves out what does not fit. Its corners are those of a
## surface of the theme, drawn tighter by how far inside that surface it sits, so the
## two curves stay side by side. It is only looked at. ARC-21, ARC-20.

## The picture it shows.
@export var texture: Texture2D:
	set(value):
		if texture != null:
			texture.changed.disconnect(queue_redraw)
		texture = value
		if texture != null:
			texture.changed.connect(queue_redraw)
		queue_redraw()
## Whether the picture fills its box, and what does not fit is left out. Without it the
## picture shows whole, with room beside it.
@export var is_filling: bool = false:
	set(value):
		is_filling = value
		queue_redraw()
## The surface of the theme whose corners it has.
@export var surface: StringName = UiThemeConfig.POPUP:
	set(value):
		surface = value
		queue_redraw()
## How far inside that surface it sits: its corners are tighter by as much.
@export_range(0.0, 32.0, 1.0, "suffix:px") var inset: float = 0.0:
	set(value):
		inset = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_RESIZED:
		queue_redraw()


## Returns where in its box the picture shows.
func get_shown_rect() -> Rect2:
	if texture == null or is_filling:
		return Rect2(Vector2.ZERO, size)
	var picture: Vector2 = texture.get_size()
	if picture.x <= 0.0 or picture.y <= 0.0:
		return Rect2(Vector2.ZERO, size)
	var shown: Vector2 = picture * minf(size.x / picture.x, size.y / picture.y)
	return Rect2((size - shown) / 2.0, shown)


## Returns the radius of its corners: its surface's, less how far inside it sits, and
## never more than half of what shows.
func get_corner_radius() -> float:
	var shown: Vector2 = get_shown_rect().size
	var radius: float = get_theme_constant(UiThemeConfig.CORNER_RADIUS, surface) - inset
	return clampf(radius, 0.0, minf(shown.x, shown.y) / 2.0)


func _draw() -> void:
	var box: Rect2 = get_shown_rect()
	if texture == null or box.size.x <= 0.0 or box.size.y <= 0.0:
		return
	# The part of the picture that shows: all of it, or the middle that fills the box.
	var part := Rect2(Vector2.ZERO, Vector2.ONE)
	var picture: Vector2 = texture.get_size()
	if is_filling and picture.x > 0.0 and picture.y > 0.0:
		var scale: float = maxf(box.size.x / picture.x, box.size.y / picture.y)
		part.size = box.size / (picture * scale)
		part.position = (Vector2.ONE - part.size) / 2.0
	var points: PackedVector2Array = UiPanel.outline_of(box, get_corner_radius())
	var uvs := PackedVector2Array()
	for point: Vector2 in points:
		uvs.append(part.position + (point - box.position) / box.size * part.size)
	draw_colored_polygon(points, Color.WHITE, uvs, texture)
