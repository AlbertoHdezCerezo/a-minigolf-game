class_name ShotController
extends Node
## Turns a pull-back into a shot: aims while dragging, shoots on release past the cancel
## distance, and cancels inside it. Only while the ball is at rest. The drag starts anywhere
## on screen: the pull is how far the finger moved from where it went down, measured on the
## ball's horizontal plane as the viewport's camera shows it. SHOT-01, SHOT-02, SHOT-03,
## ARC-12.

## A pull-back started with the ball at rest.
signal aim_started(aim: AimData)
## The finger moved while aiming.
signal aim_changed(aim: AimData)
## The shot was dropped: released inside the cancel distance, the drag was cancelled, the hole
## was reset, or the ball moved while aiming.
signal aim_cancelled
## The ball was shot with [member AimData.velocity].
signal shot_fired(aim: AimData)

## Distances, power curve and speed, read on every move so live changes apply at once (DBG-01).
@export var config: ShotConfig
## The ball to shoot. Set by the level.
@export var ball: Ball

var _aim := AimData.new()
var _is_aiming: bool = false

@onready var _drag: Draggable = %ShotDrag


func _ready() -> void:
	if config == null or ball == null:
		push_error("%s needs a config and a ball." % get_path())
		return
	_drag.drag_started.connect(_on_drag_drag_started)
	_drag.drag_moved.connect(_on_drag_drag_moved)
	_drag.drag_ended.connect(_on_drag_drag_ended)
	_drag.drag_cancelled.connect(_on_drag_drag_cancelled)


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


## Drops the shot being aimed, if any (FLOW-03).
func cancel() -> void:
	if not _is_aiming:
		return
	_is_aiming = false
	aim_cancelled.emit()


func _on_drag_drag_started(drag_data: DragData) -> void:
	if not ball.is_at_rest:
		return  # a drag that starts while the ball moves does nothing (SHOT-03)
	if not _update(drag_data):
		return
	_is_aiming = true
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
	ball.shoot(_aim.velocity)
	shot_fired.emit(_aim)


func _on_drag_drag_cancelled(_drag_data: DragData) -> void:
	cancel()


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
	_aim.pull = to - from
	return true
