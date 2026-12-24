class_name UiGradientSwatch
extends Control
## A round sample of a gradient, from its first colour at the top to its last at the
## bottom: the sky of a biome beside its name. It has a thin ring in the ink, so a colour
## close to what is behind it still shows. It is only looked at. ARC-21.

## How many points its circle is drawn with.
const POINTS: int = 48
## How many colours of the gradient it draws.
const STEPS: int = 64

## The gradient it shows.
@export var gradient: Gradient:
	set(value):
		gradient = value
		_texture.gradient = value
		queue_redraw()

var _texture := GradientTexture2D.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texture.width = 1
	_texture.height = STEPS
	_texture.fill_from = Vector2(0.5, 0.0)
	_texture.fill_to = Vector2(0.5, 1.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	if gradient == null:
		return
	var centre: Vector2 = size / 2.0
	var ring_width: float = UiThemeConfig.border_width_in(self)
	var radius: float = minf(size.x, size.y) / 2.0 - ring_width / 2.0
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for index: int in POINTS:
		var way := Vector2.from_angle(TAU * index / POINTS)
		points.append(centre + way * radius)
		uvs.append(Vector2(0.5, 0.5) + way * 0.5)
	draw_colored_polygon(points, Color.WHITE, uvs, _texture)
	var ink: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_MAIN)
	draw_arc(centre, radius, 0.0, TAU, POINTS, ink, ring_width, true)
