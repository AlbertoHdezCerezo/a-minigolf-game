class_name CameraPivot
extends Node3D
## What the camera hangs from: it holds the tilt, turns the view around the vertical axis as
## the player drags, and settles on the nearest 90° view. SCN-02, SCN-04, DBG-01, ARC-06.

## The angle between two rest views.
const REST_STEP: float = PI / 2.0

## Angles, turning and settling. Given by the CameraRig; changes show at once (DBG-01).
var config: CameraConfig:
	set = _set_config

var _is_dragging: bool = false
var _settle_tween: Tween


## Returns the rest view closest to [param yaw]: [param first] plus a whole number of 90°
## steps, in radians.
static func nearest_rest_yaw(yaw: float, first: float) -> float:
	return first + roundf((yaw - first) / REST_STEP) * REST_STEP


## Goes back to the first rest view at once, dropping any turn under way.
func reset() -> void:
	_is_dragging = false
	_stop_settling()
	rotation.y = deg_to_rad(config.start_yaw_degrees)


## Eases back to the first rest view, the short way round, dropping any turn under way. With
## [param is_eased] off, it is there at once.
func turn_back(is_eased: bool = true) -> void:
	if not is_eased:
		reset()
		return
	_is_dragging = false
	var first: float = deg_to_rad(config.start_yaw_degrees)
	_settle_to(first + roundf((rotation.y - first) / TAU) * TAU)


## Turns the view as the pointer moves [param screen_delta_x] pixels across the screen, as
## if the player turned the hole by hand (SCN-04).
func drag(screen_delta_x: float) -> void:
	_is_dragging = true
	_stop_settling()
	rotation.y -= _screen_to_radians(screen_delta_x)


## Ends a turn: the view eases to the nearest rest view, and a pointer still moving at
## [param screen_velocity_x] pixels per second carries it on to the next one, never further,
## however fast the flick (SCN-04).
func release(screen_velocity_x: float) -> void:
	_is_dragging = false
	var first: float = deg_to_rad(config.start_yaw_degrees)
	var here: float = nearest_rest_yaw(rotation.y, first)
	var spin: float = -_screen_to_radians(screen_velocity_x)
	var target: float = nearest_rest_yaw(rotation.y + spin * config.flick_lookahead_time, first)
	_settle_to(clampf(target, here - REST_STEP, here + REST_STEP))


func _set_config(value: CameraConfig) -> void:
	if config:
		config.changed.disconnect(_on_config_changed)
	config = value
	if config:
		config.changed.connect(_on_config_changed)
		_tilt()
		reset()


func _on_config_changed() -> void:
	_tilt()
	if not _is_dragging:
		_stop_settling()
		rotation.y = nearest_rest_yaw(rotation.y, deg_to_rad(config.start_yaw_degrees))


## Looks down from the configured elevation. The node turns around the vertical first and
## tilts second, so neither angle disturbs the other.
func _tilt() -> void:
	rotation.x = -deg_to_rad(config.elevation_degrees)


func _screen_to_radians(pixels: float) -> float:
	var screen_width: float = get_viewport().get_visible_rect().size.x
	return deg_to_rad(pixels / screen_width * config.turn_degrees_per_screen_width)


func _settle_to(target: float) -> void:
	_stop_settling()
	if config.settle_time <= 0.0:
		rotation.y = target
		return
	_settle_tween = create_tween().set_trans(config.settle_transition).set_ease(config.settle_ease)
	_settle_tween.tween_property(self, ^"rotation:y", target, config.settle_time)


func _stop_settling() -> void:
	if _settle_tween:
		_settle_tween.kill()
		_settle_tween = null
