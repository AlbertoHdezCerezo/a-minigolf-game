class_name InputRouter
extends Node
## Turns one finger's touches into drags and hands each to the Draggable that takes it: a press
## and drag, or a double press and drag (two presses close in time and place). Follows only the
## finger of the drag: taps of several fingers are the TapDetector's. Reads touch only: with
## "emulate touch from mouse" on and "emulate mouse from touch" off, the mouse arrives as touch
## and the desktop runs the phone's controls. Listens to unhandled input, so UI controls get
## their events first. One per game. SHOT-01, SCN-04, PLAT-01, ARC-11.

## How many recent positions are kept to measure a drag's speed: about half a second of
## 120 Hz touch, the longest velocity window.
const VELOCITY_SAMPLES: int = 64
## No finger.
const NO_FINGER: int = -1

## Double presses, taps and drag speeds.
@export var config: InputConfig
## Turned off while a Draggable holds a drag, so a shot or a turn never ends in a tap. Optional.
@export var tap_detector: TapDetector

var _drag := DragData.new()
var _owner: Draggable
## The finger of the drag, or NO_FINGER.
var _finger: int = NO_FINGER
var _start_time: float = 0.0
## When a second finger last cancelled a drag: presses soon after belong to that tap.
var _second_finger_time: float = -INF
var _last_release_time: float = -INF
var _last_release_position: Vector2
## Recent positions and times of the drag, oldest first.
var _sample_positions: Array[Vector2] = []
var _sample_times: Array[float] = []


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_on_finger_down(touch.index, touch.position)
		elif touch.index == _finger and touch.canceled:
			_cancel_drag()
		elif touch.index == _finger:
			_on_finger_up(touch.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var motion := event as InputEventScreenDrag
		if motion.index == _finger:
			_on_finger_moved(motion.position)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			_cancel_drag()
		_:
			pass


## Seconds on a steady clock. A test double replaces it to control time.
func _now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0


func _on_finger_down(finger: int, at: Vector2) -> void:
	if finger == _finger:
		# Pressed again without its lift, lost outside the page: start afresh.
		_cancel_drag()
	elif _finger != NO_FINGER:
		# A second finger makes the gesture a tap, so a reset that lands on the ball never
		# starts a shot.
		_cancel_drag()
		_second_finger_time = _now()
		return
	if _now() - _second_finger_time <= config.tap_time:
		return
	_begin(finger, at)


func _on_finger_moved(at: Vector2) -> void:
	if _is_owner_listening():
		_move(at)
	else:
		_cancel_drag()


func _on_finger_up(at: Vector2) -> void:
	if _is_owner_listening():
		_end(at)
	else:
		_cancel_drag()


func _begin(finger: int, at: Vector2) -> void:
	_finger = finger
	_start_time = _now()
	_drag.press_count = 2 if _is_double_press(at) else 1
	_drag.start_position = at
	_drag.position = at
	_drag.delta = Vector2.ZERO
	_drag.velocity = Vector2.ZERO
	_drag.duration = 0.0
	_sample_positions.clear()
	_sample_times.clear()
	_add_sample(at, 0.0)
	_owner = _first_taker(_drag)
	if _owner:
		_set_taps_on(false)
		_owner.begin(_drag)


func _move(at: Vector2) -> void:
	_drag.delta = at - _drag.position
	_drag.position = at
	_drag.duration = _now() - _start_time
	_add_sample(at, _drag.duration)
	if _owner:
		_owner.move(_drag)


func _end(at: Vector2) -> void:
	if at != _drag.position:
		_move(at)
	# The lift is a sample too, so a finger held still before lifting has no speed.
	_drag.duration = _now() - _start_time
	_add_sample(at, _drag.duration)
	_drag.velocity = _recent_velocity()
	if _owner:
		_owner.end(_drag)
	# Recorded even when nobody took the drag: that is what makes a double press work.
	_last_release_time = _now()
	_last_release_position = at
	_finger = NO_FINGER
	_owner = null
	_set_taps_on(true)


## Stops the drag under way, if any, before its finger lifts.
func _cancel_drag() -> void:
	if is_instance_valid(_owner):
		_owner.cancel(_drag)
	_finger = NO_FINGER
	_owner = null
	_set_taps_on(true)


func _set_taps_on(is_on: bool) -> void:
	if tap_detector:
		tap_detector.enabled = is_on


## Whether the Draggable that took the drag still wants it: it was not freed, disabled or
## taken out of the tree since. A drag nobody took has no one to lose.
func _is_owner_listening() -> bool:
	if _owner == null:
		return true
	return is_instance_valid(_owner) and _owner.enabled and _owner.is_inside_tree()


func _is_double_press(at: Vector2) -> bool:
	var is_quick: bool = _now() - _last_release_time <= config.double_press_time
	var is_close: bool = (
		at.distance_to(_last_release_position) <= config.double_press_distance * _screen_width()
	)
	return is_quick and is_close


## Returns the enabled Draggable with the highest priority that takes [param drag], or null.
## Looked up on each press, not each frame.
func _first_taker(drag: DragData) -> Draggable:
	var best: Draggable = null
	for node: Node in get_tree().get_nodes_in_group(Draggable.GROUP):
		var draggable := node as Draggable
		if draggable == null or not draggable.enabled or not draggable.accepts(drag):
			continue
		if best == null or draggable.priority > best.priority:
			best = draggable
	return best


func _add_sample(at: Vector2, time: float) -> void:
	if _sample_positions.size() == VELOCITY_SAMPLES:
		_sample_positions.pop_front()
		_sample_times.pop_front()
	_sample_positions.append(at)
	_sample_times.append(time)


## Returns the drag's speed over the last [member InputConfig.velocity_window]: zero when the
## finger stood still for that long. Measured from the newest sample at or before the window's
## start, so a frame hitch that leaves only the lift inside the window gives no false flick.
func _recent_velocity() -> Vector2:
	var last: int = _sample_times.size() - 1
	var oldest: int = last
	while oldest > 0 and _sample_times[last] - _sample_times[oldest] < config.velocity_window:
		oldest -= 1
	var elapsed: float = _sample_times[last] - _sample_times[oldest]
	if elapsed <= 0.0:
		return Vector2.ZERO
	return (_sample_positions[last] - _sample_positions[oldest]) / elapsed


func _screen_width() -> float:
	return get_viewport().get_visible_rect().size.x
