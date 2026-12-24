class_name UiColourSwatch
extends UiPressable
## A round sample of one colour, that can be picked. It always has a thin ring in the ink,
## so a colour close to what is behind it still shows; picked, a second ring a little way
## out. ARC-21, ARC-11.

## The colour it shows.
@export var colour: Color = Color.WHITE:
	set(value):
		colour = value
		queue_redraw()
## Whether it is the one picked.
@export var is_picked: bool = false:
	set(value):
		is_picked = value
		queue_redraw()
## How thick its rings are.
@export_range(0.5, 4.0, 0.5, "suffix:px") var ring_width: float = 1.0:
	set(value):
		ring_width = value
		queue_redraw()
## The space between its two rings.
@export_range(0.0, 8.0, 0.5, "suffix:px") var ring_gap: float = 2.0:
	set(value):
		ring_gap = value
		queue_redraw()


func _draw() -> void:
	var centre: Vector2 = size / 2.0
	var ink: Color = _ink(UiThemeConfig.INK_MAIN)
	var outer: float = minf(size.x, size.y) / 2.0
	var inner: float = outer - ring_gap - ring_width
	var points: int = 48
	draw_circle(centre, inner, Color(colour, 1.0))
	draw_arc(centre, inner - ring_width / 2.0, 0.0, TAU, points, ink, ring_width, true)
	if is_picked or is_lit():
		var strength: float = 1.0 if is_picked else _light
		var ring := Color(ink, ink.a * strength)
		draw_arc(centre, outer - ring_width / 2.0, 0.0, TAU, points, ring, ring_width, true)


func _show() -> void:
	super()
	queue_redraw()
