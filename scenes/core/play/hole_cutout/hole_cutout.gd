class_name HoleCutout
extends Node3D
## The occlusion cutout of a hole: it keeps the ball visible behind the hole's ground and walls.
## It joins the parts of lib/occlusion, which know nothing about minigolf: a probe that watches
## the ball and a cutout that opens round it. SCN-07, ARC-07.

## The ball to keep visible. Set it once both are in the tree.
var ball: Ball:
	set(value):
		ball = value
		_probe.target = ball.shown
		_probe.place = ball
## Whether the cutout may open: off, it closes with its fade.
var is_enabled: bool:
	get:
		return _cutout.is_enabled
	set(value):
		_cutout.is_enabled = value

@onready var _probe: OcclusionProbe = %OcclusionProbe
@onready var _cutout: OcclusionCutout = %OcclusionCutout


## Closes the circle at once, for a ball that was put somewhere else, and lets it open there.
func start_again() -> void:
	is_enabled = true
	_cutout.start_again()
