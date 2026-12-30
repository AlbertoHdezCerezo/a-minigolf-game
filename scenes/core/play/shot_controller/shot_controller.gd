class_name ShotController
extends Node
## Turns a pull-back into a shot: aims while dragging, shoots on release past the cancel
## distance, and cancels inside it. Only while the ball is at rest. The drag starts anywhere
## on screen: the pull is how far the finger moved from where it went down, measured on the
## ball's horizontal plane as the viewport's camera shows it. A released shot is fired a
## short dive later, the time the HUD's dot takes to reach the ball. SHOT-01, SHOT-02,
## SHOT-03, SHOT-08, FLOW-09, ARC-12.

## A pull-back started with the ball at rest.
signal aim_started(aim: AimData)
## The finger moved while aiming.
signal aim_changed(aim: AimData)
## The shot was dropped: released inside the cancel distance, the drag was cancelled, the hole
## was reset, shooting was switched off, or the ball moved while aiming or during the dive.
signal aim_cancelled
## The finger let go of an armed shot: the ball is shot after [member ShotConfig.dive_time].
signal shot_released(aim: AimData)
## The ball was shot with [member AimData.velocity].
signal shot_fired(aim: AimData)

## Distances, power curve and speed, read on every move so live changes apply at once (DBG-01).
@export var config: ShotConfig
## The ball to shoot. Set by the level.
@export var ball: Ball

## Off, no pull-back aims or shoots, and the shot being aimed or on its way is dropped. The
## level game loop turns it off once the ball is holed or the level failed (FLOW-02).
var enabled: bool = true:
	set(value):
		enabled = value
		if not enabled:
			cancel()

## Whether a released shot waits on its way to the ball, to go on from there (FLOW-09).
var is_held: bool = false:
	set(value):
		is_held = value
		set_physics_process(is_diving() and not is_held)

var _aim := AimData.new()
var _is_aiming: bool = false
## The drag that aims.
var _aiming_drag: DragData
## Seconds until the released shot is fired; below zero while none is on its way.
var _dive_left: float = -1.0

@onready var _drag: Draggable = %ShotDrag


func _ready() -> void:
	if config == null or ball == null:
		push_error("%s needs a config and a ball." % get_path())
		return
	_drag.drag_started.connect(_on_drag_drag_started)
	_drag.drag_moved.connect(_on_drag_drag_moved)
	_drag.drag_ended.connect(_on_drag_drag_ended)
	_drag.drag_cancelled.connect(_on_drag_drag_cancelled)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not is_diving():
		return
	_dive_left = maxf(_dive_left - delta, 0.0)
	if _dive_left <= 0.0:
		_fire()


## Returns whether a release at [param pull_distance] metres shoots: past the cancel distance.
static func is_armed_at(pull_distance: float, shot_config: ShotConfig) -> bool:
	return pull_distance > shot_config.cancel_distance


## Returns the power of a pull of [param pull_distance] metres: 0 up to the cancel distance,
## rising to 1 at the max-power distance, then staying at 1. With a max-power distance tuned
## down to the cancel distance or below it, every armed pull has full power.
static func power_at(pull_distance: float, shot_config: ShotConfig) -> float:
	if shot_config.max_power_distance <= shot_config.cancel_distance:
		return 1.0 if is_armed_at(pull_distance, shot_config) else 0.0
	var share: float = inverse_lerp(
		shot_config.cancel_distance, shot_config.max_power_distance, pull_distance
	)
	return pow(clampf(share, 0.0, 1.0), shot_config.power_exponent)


## Returns the velocity a shot along [param direction] gives the ball at [param power], 0 to 1.
static func launch_velocity(direction: Vector3, power: float, shot_config: ShotConfig) -> Vector3:
	return direction * power * shot_config.max_speed


## Drops the shot being aimed or on its way, if any (FLOW-03).
func cancel() -> void:
	if not _is_aiming and not is_diving():
		return
	_is_aiming = false
	_end_dive()
	aim_cancelled.emit()


## Aims again with the finger where it is, for a view that slid under it (FLOW-08).
func measure_again() -> void:
	if _is_aiming and _update(_aiming_drag):
		aim_changed.emit(_aim)


## Whether a shot was released and is not fired yet (SHOT-08).
func is_diving() -> bool:
	return _dive_left >= 0.0


func _on_drag_drag_started(drag_data: DragData) -> void:
	if not enabled or not ball.is_at_rest or is_diving():
		# Switched off, or the ball moves or is about to: the drag does nothing (SHOT-03).
		return
	if not _update(drag_data):
		return
	_is_aiming = true
	_aiming_drag = drag_data
	aim_started.emit(_aim)


func _on_drag_drag_moved(drag_data: DragData) -> void:
	if _is_aiming and _update(drag_data):
		aim_changed.emit(_aim)


func _on_drag_drag_ended(drag_data: DragData) -> void:
	if not _is_aiming:
		return
	# A ball that moved while aiming, by itself or shot another way, would ignore the shot.
	if not _update(drag_data) or not _aim.is_armed or not ball.is_at_rest:
		cancel()
		return
	_is_aiming = false
	_dive_left = maxf(config.dive_time, 0.0)
	shot_released.emit(_aim)
	if _dive_left <= 0.0:
		_fire()
	else:
		set_physics_process(true)


func _on_drag_drag_cancelled(_drag_data: DragData) -> void:
	if _is_aiming:
		cancel()  # a released shot is no longer the drag's to drop


## The dive is over: shoots the ball, unless it left rest by itself meanwhile.
func _fire() -> void:
	if not is_diving():
		return
	if not ball.is_at_rest:
		cancel()
		return
	_end_dive()
	ball.shoot(_aim.velocity)
	shot_fired.emit(_aim)


func _end_dive() -> void:
	_dive_left = -1.0
	set_physics_process(false)


## Works out the aim for [param drag_data]. False without a camera to see the finger through.
func _update(drag_data: DragData) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false
	var centre: Vector3 = ball.global_position
	_aim.config = config
	_aim.ball_position = centre
	var from: Vector3 = ScreenProjection.screen_to_world(camera, drag_data.start_position, centre.y)
	var to: Vector3 = ScreenProjection.screen_to_world(camera, drag_data.position, centre.y)
	_aim.anchor_position = from
	_aim.pull = to - from
	return true
