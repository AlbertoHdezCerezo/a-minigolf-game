class_name LevelEditorPhoneFrame
extends Control
## The outline of a phone over the editor's view: a level has to fit inside it. What is
## outside the phone is dimmed, and filled while the level is played, so the phone is all
## there is to look at. It draws only; the view says where the phone is.

const CORNER_RADIUS: float = 30.0
## The height of the phone on the design's screen, where its corners have that radius.
const DESIGN_HEIGHT: float = 664.0
## How dark the view is outside the phone while the level is edited.
const DIM: Color = Color(0.0, 0.0, 0.0, 0.4)
const CORNER_STEPS: int = 12

## Where the phone is, in the frame's own space.
var phone: Rect2:
	set(value):
		phone = value
		queue_redraw()

## The colour of the outline.
var ink: Color = LevelEditorLook.INK:
	set(value):
		ink = value
		queue_redraw()

## Whether the level is being played: what is outside the phone is then filled with
## [member shade].
var is_playing: bool = false:
	set(value):
		is_playing = value
		queue_redraw()

var shade: Color = Color.BLACK:
	set(value):
		shade = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The radius of the phone's corners, for a phone of the size it is now.
func get_corner_radius() -> float:
	return minf(CORNER_RADIUS * phone.size.y / DESIGN_HEIGHT, phone.size.x * 0.2)


func _draw() -> void:
	if not phone.has_area():
		return
	var radius: float = get_corner_radius()
	var outline: PackedVector2Array = LevelEditorButton.rounded_outline(phone, radius)
	_draw_outside(outline, shade if is_playing else DIM)
	outline.append(outline[0])
	draw_polyline(outline, ink, LevelEditorLook.OUTLINE, true)


## Fills everything but the phone: the four bands round it, and the four corners between
## its rounded outline and its box.
func _draw_outside(outline: PackedVector2Array, color: Color) -> void:
	var bands: Array[Rect2] = [
		Rect2(0.0, 0.0, size.x, phone.position.y),
		Rect2(0.0, phone.end.y, size.x, size.y - phone.end.y),
		Rect2(0.0, phone.position.y, phone.position.x, phone.size.y),
		Rect2(phone.end.x, phone.position.y, size.x - phone.end.x, phone.size.y),
	]
	for band: Rect2 in bands:
		if band.has_area():
			draw_rect(band, color)
	var corners: PackedVector2Array = [
		Vector2(phone.end.x, phone.position.y),
		phone.end,
		Vector2(phone.position.x, phone.end.y),
		phone.position,
	]
	var per_corner: int = outline.size() / corners.size()
	for index: int in corners.size():
		var piece: PackedVector2Array = [corners[index]]
		piece.append_array(outline.slice(index * per_corner, (index + 1) * per_corner))
		draw_colored_polygon(piece, color)
