class_name PinchDetector
extends Node
## Reports a pinch: two fingers that spread or close. A pinch starts once a finger moves past
## [member InputConfig.tap_distance], so a tap of two fingers is never one, and ends when a
## finger lifts or a third comes down. It watches touches without taking them, like the
## TapDetector, so the DragInputRouter still sees them. On desktop and the web, a notch of
## the mouse wheel, a pinch on the trackpad and a scroll on it are each a whole short pinch;
## those are taken, after the UI had its turn, and ignored while a finger is down. SCN-08,
## PLAT-01, ARC-11.

## The fingers spread by [param factor] since the last report, above 1 when they move apart.
signal pinched(factor: float)
## The pinch is over: a finger lifted, a third came down, or the touch was lost.
signal pinch_ended

## How many fingers pinch.
const FINGERS: int = 2
## Fingers closer than this, in pixels, say nothing about how much they spread.
const MIN_SPREAD: float = 1.0

## The distance a finger moves before a pinch starts, and the wheel's step and pace.
@export var config: InputConfig

## Where each finger now down is, by index.
var _fingers: Dictionary[int, Vector2] = {}
## Where each finger was when the two of them were first down together.
var _starts: Dictionary[int, Vector2] = {}
## The two fingers of the pinch, by index.
var _pair: Array[int] = []
var _is_pinching: bool = false
## The distance between the fingers at the last report.
var _spread: float = 0.0
var _last_wheel_time: float = -INF


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_fingers[touch.index] = touch.position
		else:
			_fingers.erase(touch.index)
		_on_fingers_changed()
	elif event is InputEventScreenDrag:
		var motion := event as InputEventScreenDrag
		if _fingers.has(motion.index):
			_fingers[motion.index] = motion.position
			_on_finger_moved(motion.index)


func _unhandled_input(event: InputEvent) -> void:
	if not _fingers.is_empty():
		return
	var factor: float = 1.0
	if event is InputEventMagnifyGesture:
		factor = (event as InputEventMagnifyGesture).factor
	elif event is InputEventPanGesture:
		# A scroll up zooms in, as a wheel turned up does.
		factor = pow(config.wheel_zoom_step, -(event as InputEventPanGesture).delta.y)
	elif event is InputEventMouseButton:
		factor = pow(config.wheel_zoom_step, _wheel_turn(event as InputEventMouseButton))
	else:
		return
	if is_equal_approx(factor, 1.0):
		return
	pinched.emit(factor)
	pinch_ended.emit()
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_DISABLED:
			_fingers.clear()
			_on_fingers_changed()
		_:
			pass


## Seconds on a steady clock. A test double replaces it to control time.
func _now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0


## A finger came down or lifted: the pinch under way is over, and two fingers left down may
## start another.
func _on_fingers_changed() -> void:
	if _is_pinching:
		_is_pinching = false
		pinch_ended.emit()
	_starts.clear()
	_pair.clear()
	if _fingers.size() == FINGERS:
		_starts.assign(_fingers)
		_pair.assign(_fingers.keys())


func _on_finger_moved(finger: int) -> void:
	if _starts.is_empty():
		return
	var spread: float = _fingers[_pair[0]].distance_to(_fingers[_pair[1]])
	if _is_pinching:
		if spread >= MIN_SPREAD and _spread >= MIN_SPREAD:
			pinched.emit(spread / _spread)
		_spread = spread
		return
	var moved: float = _fingers[finger].distance_to(_starts[finger])
	if moved > config.tap_distance * get_viewport().get_visible_rect().size.x:
		# Measured from here on, so the view does not jump by what the fingers moved to
		# start the pinch.
		_is_pinching = true
		_spread = spread


## Returns how many notches [param button] turned the wheel: above zero to zoom in, zero
## when it is no wheel or a release. Notches that come faster than
## [member InputConfig.wheel_notch_time] count for less: a browser sends a trackpad's scroll
## as a burst of them, which would zoom all the way in a blink.
func _wheel_turn(button: InputEventMouseButton) -> float:
	var direction: float = 0.0
	match button.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			direction = 1.0
		MOUSE_BUTTON_WHEEL_DOWN:
			direction = -1.0
		_:
			return 0.0
	if not button.pressed:
		return 0.0
	# One notch for each event, whatever factor it carries: what a factor is worth changes
	# from one system to the next.
	var notches: float = 1.0
	var elapsed: float = _now() - _last_wheel_time
	_last_wheel_time = _now()
	if config.wheel_notch_time > 0.0:
		notches = minf(notches, elapsed / config.wheel_notch_time)
	return direction * notches
