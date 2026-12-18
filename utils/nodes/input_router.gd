class_name InputRouter
extends Node
## Turns touches into gestures and hands each drag to the Draggable that takes it: a press and
## drag, a double press and drag (two presses close in time and place), and a tap with several
## fingers. Reads touch only: with "emulate touch from mouse" on and "emulate mouse from touch"
## off, the mouse arrives as touch and the desktop runs the phone's controls. Listens to
## unhandled input, so UI controls get their events first. One per game.
## SHOT-01, SCN-04, FLOW-03, PLAT-01, ARC-11.

## A tap with [param finger_count] fingers, two or more: every finger lifted soon after the
## first went down, none of them moved.
signal tapped(finger_count: int)

## How many recent positions are kept to measure a drag's speed: about half a second of
## 120 Hz touch, the longest velocity window.
const VELOCITY_SAMPLES: int = 64
## The finger count of a tap the router reports: a single finger is a press, not a tap.
const MIN_TAP_FINGERS: int = 2
## No finger.
const NO_FINGER: int = -1

## Double presses, taps and drag speeds.
@export var config: InputConfig

var _drag := DragData.new()
var _owner: Draggable
## The finger of the drag under way, or NO_FINGER.
var _finger: int = NO_FINGER
## Where each finger now down went down, by index.
var _fingers: Dictionary[int, Vector2] = {}
var _gesture_start_time: float = 0.0
var _most_fingers: int = 0
var _can_be_tap: bool = false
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
		elif touch.canceled:
			_cancel()
		else:
			_on_finger_up(touch.index, touch.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var motion := event as InputEventScreenDrag
		_on_finger_moved(motion.index, motion.position)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			_cancel()
		_:
			pass


## Seconds on a steady clock. A test double replaces it to control time.
func _now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0


func _on_finger_down(finger: int, at: Vector2) -> void:
	# A finger pressed again, or a press long after a gesture whose drag is over, means a lift
	# was lost (outside the page, after a blur): start afresh rather than stay stuck with
	# fingers that are no longer down.
	var is_stale: bool = (
		not _fingers.is_empty()
		and _finger == NO_FINGER
		and _now() - _gesture_start_time > config.tap_time
	)
	if _fingers.has(finger) or is_stale:
		_cancel()
	if _fingers.is_empty():
		_gesture_start_time = _now()
		_most_fingers = 0
		_can_be_tap = true
	_fingers[finger] = at
	_most_fingers = maxi(_most_fingers, _fingers.size())
	if _fingers.size() == 1:
		_begin(finger, at)
	elif _finger != NO_FINGER:
		# A second finger turns the gesture into a tap, so a reset that lands on the ball
		# never starts a shot.
		_cancel_drag()


func _on_finger_moved(finger: int, at: Vector2) -> void:
	if not _fingers.has(finger):
		return
	if finger == _finger and not _is_owner_listening():
		_cancel_drag()
	if at.distance_to(_fingers[finger]) > config.tap_distance * _screen_width():
		_can_be_tap = false
	if finger == _finger:
		_move(at)


func _on_finger_up(finger: int, at: Vector2) -> void:
	if not _fingers.has(finger):
		return
	if finger == _finger and not _is_owner_listening():
		_cancel_drag()
	if finger == _finger:
		_end(at)
	_fingers.erase(finger)
	if not _fingers.is_empty():
		return
	var is_quick: bool = _now() - _gesture_start_time <= config.tap_time
	if _most_fingers >= MIN_TAP_FINGERS and _can_be_tap and is_quick:
		tapped.emit(_most_fingers)


func _begin(finger: int, at: Vector2) -> void:
	_finger = finger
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
		_owner.begin(_drag)


func _move(at: Vector2) -> void:
	_drag.delta = at - _drag.position
	_drag.position = at
	_drag.duration = _now() - _gesture_start_time
	_add_sample(at, _drag.duration)
	if _owner:
		_owner.move(_drag)


func _end(at: Vector2) -> void:
	if at != _drag.position:
		_move(at)
	# The lift is a sample too, so a finger held still before lifting has no speed.
	_drag.duration = _now() - _gesture_start_time
	_add_sample(at, _drag.duration)
	_drag.velocity = _recent_velocity()
	if _owner:
		_owner.end(_drag)
	# Recorded even when nobody took the drag: that is what makes a double press work.
	_last_release_time = _now()
	_last_release_position = at
	_finger = NO_FINGER
	_owner = null


## Stops the gesture under way, if any: the drag is cancelled and its fingers forgotten, so
## their lifts start nothing.
func _cancel() -> void:
	_cancel_drag()
	_fingers.clear()
	_can_be_tap = false


func _cancel_drag() -> void:
	if is_instance_valid(_owner):
		_owner.cancel(_drag)
	_finger = NO_FINGER
	_owner = null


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
