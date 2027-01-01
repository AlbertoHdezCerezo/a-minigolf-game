class_name UiColourSwatch
extends UiPressable
## A round sample of one colour, that can be picked. It always has a thin ring in the ink,
## so a colour close to what is behind it still shows; picked, a second ring a little way
## out. One whose colour is changed and not kept yet has a dot in the accent ink at its top
## right, so the change is seen without comparing colours. ARC-21, ARC-11.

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
## Whether its colour is changed and not kept yet: it has a dot.
@export var is_changed: bool = false:
	set(value):
		is_changed = value
		queue_redraw()
## How wide the dot of a changed colour is, as a share of the swatch.
@export_range(0.1, 0.5, 0.01) var changed_dot_share: float = 0.3:
	set(value):
		changed_dot_share = value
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
	var ring_width: float = UiThemeConfig.border_width_in(self)
	var inner: float = outer - ring_gap - ring_width
	var points: int = 48
	draw_circle(centre, inner, Color(colour, 1.0))
	draw_arc(centre, inner - ring_width / 2.0, 0.0, TAU, points, ink, ring_width, true)
	if is_picked or is_lit():
		var strength: float = 1.0 if is_picked else _light.value
		var ring := Color(ink, ink.a * strength)
		draw_arc(centre, outer - ring_width / 2.0, 0.0, TAU, points, ring, ring_width, true)
	if is_changed:
		# The dot sits on the outer ring, with a rim of what is behind it so it reads over
		# any colour.
		var radius: float = outer * changed_dot_share
		var at: Vector2 = centre + Vector2(outer - radius, radius - outer)
		draw_circle(at, radius + ring_width, _ink(UiThemeConfig.INK_INVERSE))
		draw_circle(at, radius, _ink(UiThemeConfig.INK_ACCENT))


func _show() -> void:
	super()
	queue_redraw()
