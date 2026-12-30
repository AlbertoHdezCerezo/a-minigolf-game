class_name HoleCutout
extends Node3D
## The occlusion cutout of a hole: it keeps the ball visible behind the hole's ground and walls.
## It joins the parts of lib/occlusion, which know nothing about minigolf: a probe that watches
## the ball and a cutout that opens round it. The floor the ball can go on to stays whole in the
## circle (KeptPartsFinder). SCN-07, ARC-07.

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

var _kept_parts: KeptPartsFinder

@onready var _probe: OcclusionProbe = %OcclusionProbe
@onready var _cutout: OcclusionCutout = %OcclusionCutout


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	# Switched off, it closes with the parts it had.
	if _kept_parts == null or camera == null or not _cutout.is_open or not is_enabled:
		return
	var centre: Vector3 = _probe.get_drawn_centre()
	_cutout.kept_parts = _kept_parts.find(
		centre,
		_probe.get_points(camera),
		centre.y + _probe.get_target_radius(),
		-camera.global_basis.z,
		_cutout.config.radius
	)


## Takes the hole the ball is on: the tiles of its build, and what they were built from.
func show_hole(tiles: Array[PlacedTile], hole: HoleData, grid: CourseGridData) -> void:
	_kept_parts = KeptPartsFinder.new(tiles, hole, grid)


## Closes the circle at once, for a ball that was put somewhere else, and lets it open there.
func start_again() -> void:
	is_enabled = true
	_cutout.start_again()
