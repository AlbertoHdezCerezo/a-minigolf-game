class_name LevelEditorPhoneFrame
extends Control
## The outline of a phone over the editor's view: a level has to fit inside it. It draws
## only; the view says where the phone is.

const LINE_WIDTH: float = 2.0
const CORNER_RADIUS: float = 26.0
const COLOR: Color = Color(1.0, 1.0, 1.0, 0.7)

## Where the phone is, in the frame's own space.
var phone: Rect2:
	set(value):
		phone = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if not phone.has_area():
		return
	var outline := StyleBoxFlat.new()
	outline.draw_center = false
	outline.border_color = COLOR
	outline.set_border_width_all(roundi(LINE_WIDTH))
	outline.set_corner_radius_all(roundi(minf(CORNER_RADIUS, phone.size.x * 0.2)))
	outline.anti_aliasing_size = 1.0
	draw_style_box(outline, phone)
