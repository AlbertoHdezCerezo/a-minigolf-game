class_name LevelIntroduction
extends Node
## Introduces a level: its title says its name and its limits. Between two levels the hole arrives
## without its ball, and the dot that is left of the title becomes the ball, which falls onto the
## tee: the transition moves it all, by its own clock ([method show_at]). As the menu gives way the
## ball is already there, so only the title comes, by itself ([method play_title]), until the first
## shot. Only the picture of the ball moves: the ball waits on the tee. A hole played without a
## level has no name, and nothing to introduce. RULE-07, FLOW-07, FLOW-08, PLAT-11, ARC-34.

## How many points the trail of the ball has.
const _TRAIL_POINTS: int = 13

## Its times, and the fall of the ball.
@export var config: LevelIntroductionConfig
## The name and the limits.
@export var title: LevelTitle
## What the ball leaves behind as it falls.
@export var trail: FallTrail

## The hole of the level, set by whoever holds this.
var hole: Hole
## Whether everything only fades, in its place. The device says so until someone else does.
var is_motion_reduced: bool = DeviceMotion.is_reduced():
	set(value):
		is_motion_reduced = value
		title.is_motion_reduced = value
## What it is written in.
var ink: Color:
	set(value):
		title.ink = value
		trail.ink = value
## How high up the screen the title is: 0 at the bottom, 1 at the top.
var title_height: float:
	get:
		return 1.0 - title.line_position.y / title.get_viewport_rect().size.y
## How long all of it takes after a hole arrives, in seconds.
var length: float:
	get:
		var hud_time: float = _hud_start_time() + config.hud_in.y
		if not _has_title:
			return hud_time
		var bounces: float = config.first_bounce.y + config.second_bounce.y
		return maxf(hud_time, _landing_time() + (0.0 if is_motion_reduced else bounces))

var _has_title: bool = false
## While the title plays by itself: the seconds since it began to open, and when it begins to close.
var _title_time: float = 0.0
var _title_closes: float = 0.0
var _trail_points: PackedVector2Array


func _ready() -> void:
	title.is_motion_reduced = is_motion_reduced
	set_process(false)


## The title that plays by itself.
func _process(delta: float) -> void:
	_title_time += delta
	title.show_at(_title_time, _title_closes)
	if _title_time >= _title_closes + title.close_time:
		set_process(false)


## Gets ready to introduce the level [param level_name] with [param constraints], as they stand in
## [param state]. Nothing shows until it is asked for.
func prepare(level_name: String, constraints: Array[GameConstraint], state: LevelGameState) -> void:
	stop()
	_has_title = not level_name.is_empty()
	if _has_title:
		title.write(level_name, constraints, state)


## Shows it [param seconds] after the hole began to arrive.
func show_at(seconds: float) -> void:
	if not _has_title:
		return
	title.show_at(seconds - config.title_wait, title.open_time + _stay())
	_show_ball_at(seconds)


## Returns how much of the HUD shows [param seconds] after the hole began to arrive, from 0 to 1.
func hud_presence_at(seconds: float) -> float:
	return clampf((seconds - _hud_start_time()) / config.hud_in.y, 0.0, 1.0)


## Plays the title alone, over a ball that is there: as the menu gives way.
func play_title() -> void:
	if not _has_title:
		return
	_title_time = -config.menu_title_wait
	_title_closes = title.open_time + config.menu_title_stay
	set_process(true)


## The first shot is on its way: the title closes, once it has been open long enough to read.
func close_title() -> void:
	if is_processing():
		_title_closes = minf(_title_closes, maxf(_title_time, title.open_time + _stay()))


## Ends it where it is: the title is gone and the ball is on the tee.
func stop() -> void:
	set_process(false)
	title.hide()
	trail.hide()
	if hole != null:
		hole.ball.show_in_place()


func _show_ball_at(seconds: float) -> void:
	var ball: Ball = hole.ball
	var leaves: float = _title_close_time() + title.close_time
	var lands: float = _landing_time()
	trail.hide()
	if seconds < leaves - (0.0 if is_motion_reduced else config.emerge_time):
		ball.show_away(Vector3.ZERO, 0.0)
	elif is_motion_reduced or seconds >= length:
		ball.show_in_place()
	elif seconds < leaves:
		var grown: float = 1.0 - (leaves - seconds) / config.emerge_time
		ball.show_away(_in_the_world(_fall_at(0.0)), grown)
		_show_trail(0.0, grown)
	elif seconds < lands:
		ball.show_away(_in_the_world(_fall_at((seconds - leaves) / config.fall_time)))
		_show_trail(seconds - leaves)
	else:
		ball.show_away(Vector3.UP * _bounce_at(seconds - lands))


## Returns when the title begins to close, after the hole began to arrive.
func _title_close_time() -> float:
	return config.title_wait + title.open_time + _stay()


func _hud_start_time() -> float:
	return config.hud_in.x + (_title_close_time() if _has_title else 0.0)


func _landing_time() -> float:
	var fall: float = 0.0 if is_motion_reduced else config.fall_time
	return _title_close_time() + title.close_time + fall


func _stay() -> float:
	return config.reduced_title_stay if is_motion_reduced else config.title_stay


## Returns where the ball shows after [param share] of its fall, from where it will lie: pixels to
## the right and up. It starts where the line of the title ended.
func _fall_at(share: float) -> Vector2:
	var way: Vector2 = title.line_position - _tee_on_screen()
	var left: float = 1.0 - share
	return Vector2(way.x * left, -way.y * left + (config.hop - way.y) * share * left)


## Returns how high the ball is [param seconds] after it landed, in metres.
func _bounce_at(seconds: float) -> float:
	var bounce: Vector2 = config.first_bounce
	if seconds >= bounce.y:
		seconds -= bounce.y
		bounce = config.second_bounce
	var share: float = clampf(seconds / bounce.y, 0.0, 1.0)
	return bounce.x * 4.0 * share * (1.0 - share)


## Returns the way in the world that shows as [param on_screen], pixels to the right and up: along
## the ground and straight up, so its shadow falls where the ball will.
func _in_the_world(on_screen: Vector2) -> Vector3:
	var camera: Camera3D = hole.get_viewport().get_camera_3d()
	var tee: Vector3 = hole.ball.global_position
	var right: Vector3 = camera.global_basis.x
	var from: Vector2 = camera.unproject_position(tee)
	var pixels_right: float = camera.unproject_position(tee + right).x - from.x
	var pixels_up: float = from.y - camera.unproject_position(tee + Vector3.UP).y
	return right * on_screen.x / pixels_right + Vector3.UP * on_screen.y / pixels_up


func _tee_on_screen() -> Vector2:
	var camera: Camera3D = hole.get_viewport().get_camera_3d()
	return camera.unproject_position(hole.ball.global_position)


## Draws the trail of the ball [param fallen] seconds into its fall, for a ball [param size] as
## large.
func _show_trail(fallen: float, size: float = 1.0) -> void:
	var tee: Vector2 = _tee_on_screen()
	_trail_points.resize(_TRAIL_POINTS)
	for index: int in _TRAIL_POINTS:
		var ago: float = config.trail_time * index / (_TRAIL_POINTS - 1)
		var at: Vector2 = _fall_at(maxf(fallen - ago, 0.0) / config.fall_time)
		_trail_points[index] = tee + Vector2(at.x, -at.y)
	var camera: Camera3D = hole.get_viewport().get_camera_3d()
	var edge: Vector3 = hole.ball.global_position + camera.global_basis.x * hole.ball.config.radius
	trail.show_path(_trail_points, (camera.unproject_position(edge).x - tee.x) * size)
