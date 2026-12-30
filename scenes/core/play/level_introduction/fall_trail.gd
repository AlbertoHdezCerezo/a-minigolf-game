class_name FallTrail
extends Node2D
## The trail of a ball that falls in front of the sky, thinner and fainter towards its end. Over a
## light sky it also draws the outline of the ball: a white ball would be lost there. RULE-07,
## ART-01.

## Its width at the ball and at its end.
@export var widths: Vector2 = Vector2(3.6, 0.6)
## Its opacity at the ball, and the outline's.
@export_range(0.0, 1.0, 0.01) var opacity: float = 0.45
## How far around the ball the outline is.
@export_range(0.0, 5.0, 0.1, "suffix:px") var outline_gap: float = 0.6
## An ink darker than this is written over a light sky.
@export_range(0.0, 1.0, 0.01) var dark_ink_luminance: float = 0.5

## What it is drawn in.
var ink: Color = Color.WHITE

var _points: PackedVector2Array
var _ball_radius: float = 0.0


func _draw() -> void:
	var count: int = _points.size()
	for index: int in range(1, count):
		# The part of it under the ball is not seen.
		if _points[index].distance_to(_points[0]) < _ball_radius:
			continue
		var share: float = 1.0 - float(index) / count
		var width: float = lerpf(widths.y, widths.x, share)
		var color := Color(ink, opacity * share)
		draw_line(_points[index - 1], _points[index], color, width, true)
	if count > 0 and ink.get_luminance() < dark_ink_luminance:
		var radius: float = _ball_radius + outline_gap
		draw_circle(_points[0], radius, Color(ink, opacity), false, 1.0, true)


## Draws it through [param points], from the ball back, for a ball [param ball_radius] pixels wide
## from its middle.
func show_path(points: PackedVector2Array, ball_radius: float) -> void:
	_points = points
	_ball_radius = ball_radius
	show()
	queue_redraw()
