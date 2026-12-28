class_name DragInputRouter
extends Node
## Reads one finger's touches and says what it does: a press and drag, or a double press and
## drag (two presses close in time and place). It knows nothing about who listens: Draggables
## connect to it, bid for the drag it offers, and the one that takes it follows it. Follows
## only the finger of the drag: taps of several fingers are the TapDetector's. A press starts
## a drag only when no other finger is down, so a finger of a pinch put down again never aims
## a shot. Reads touch only: with "emulate touch from mouse" on and "emulate mouse from
## touch" off, the mouse arrives as touch and the desktop runs the phone's controls. Listens
## to unhandled input, so UI controls get their events first. Turned off (by its
## LoopController), it cancels the drag under way; another router can take that drag over
## first. SHOT-01, SCN-04, SCN-08, PLAT-01, ARC-11.

## A finger went down: listeners that want [param drag] bid for it ([method DragData.bid]).
signal drag_offered(drag: DragData)
## The drag began. [member DragData.taker] holds who took it, or null.
signal drag_started(drag: DragData)
## The finger moved.
signal drag_moved(drag: DragData)
## The finger lifted: [member DragData.velocity] holds its speed.
signal drag_ended(drag: DragData)
## The drag stopped before the finger lifted: focus lost, the app paused, a second finger or
## this router turned off.
signal drag_cancelled(drag: DragData)

## How many recent positions are kept to measure a drag's speed: about half a second of
## 120 Hz touch, the longest velocity window.
const VELOCITY_SAMPLES: int = 64
## No finger.
const NO_FINGER: int = -1

## Double presses, taps and drag speeds.
@export var config: InputConfig
## Turned off while a drag is taken, so a shot or a turn never ends in a tap. Optional.
@export var tap_detector: TapDetector

var _drag := DragData.new()
## The finger of the drag, or NO_FINGER.
var _finger: int = NO_FINGER
var _start_time: float = 0.0
## The fingers now down, by index, whoever took their touches.
var _fingers_down: Dictionary[int, bool] = {}
## When a second finger last cancelled a drag: presses soon after belong to that tap.
var _second_finger_time: float = -INF
var _last_release_time: float = -INF
var _last_release_position: Vector2
## Recent positions and times of the drag, oldest first.
var _sample_positions: Array[Vector2] = []
var _sample_times: Array[float] = []


## Goes on with the drag of [param other], if it has one, as a single press where its finger
## went down: this router's listeners follow it from there, and the ones of [param other] hear it
## cancelled. A finger that is just lifting ends the drag here at once: a quick flick counts
## too. For a part of the game that takes the focus with a finger already down (FLOW-08).
func take_over(other: DragInputRouter) -> void:
	if other._finger == NO_FINGER or _finger != NO_FINGER:
		return
	var finger: int = other._finger
	var at: Vector2 = other._drag.position
	_fingers_down = other._fingers_down.duplicate()
	_last_release_time = -INF
	_begin(finger, other._drag.start_position)
	_start_time = other._start_time
	_sample_positions.assign(other._sample_positions)
	_sample_times.assign(other._sample_times)
	var is_lifting: bool = not other._fingers_down.has(finger)
	other._cancel_drag()
	_move(at)
	if is_lifting:
		_end(at)


## Counts the fingers down, before anyone takes their touches. A second finger ends the
## drag wherever it lands, on the UI too.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _finger != NO_FINGER and touch.index != _finger:
				_cancel_drag()
				_second_finger_time = _now()
			_fingers_down[touch.index] = true
		else:
			_fingers_down.erase(touch.index)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_on_finger_down(touch.index, touch.position)
		elif touch.index == _finger and touch.canceled:
			_cancel_drag()
		elif touch.index == _finger:
			_end(touch.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var motion := event as InputEventScreenDrag
		if motion.index == _finger:
			_move(motion.position)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_DISABLED:
			_fingers_down.clear()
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
	elif _fingers_down.size() > 1:
		# Another finger is still down, as after a pinch: this one joins it, and drags nothing.
		return
	if _now() - _second_finger_time <= config.tap_time:
		return
	_begin(finger, at)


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
	_drag.taker = null
	drag_offered.emit(_drag)
	if _drag.taker:
		_set_taps_on(false)
	drag_started.emit(_drag)


func _move(at: Vector2) -> void:
	_drag.delta = at - _drag.position
	_drag.position = at
	_drag.duration = _now() - _start_time
	_add_sample(at, _drag.duration)
	drag_moved.emit(_drag)


func _end(at: Vector2) -> void:
	if at != _drag.position:
		_move(at)
	# The lift is a sample too, so a finger held still before lifting has no speed.
	_drag.duration = _now() - _start_time
	_add_sample(at, _drag.duration)
	_drag.velocity = _recent_velocity()
	drag_ended.emit(_drag)
	# Recorded even when nobody took the drag: that is what makes a double press work.
	_last_release_time = _now()
	_last_release_position = at
	_finger = NO_FINGER
	_drag.taker = null
	_set_taps_on(true)


## Stops the drag under way, if any, before its finger lifts.
func _cancel_drag() -> void:
	if _finger != NO_FINGER:
		drag_cancelled.emit(_drag)
	_finger = NO_FINGER
	_drag.taker = null
	_set_taps_on(true)


func _set_taps_on(is_on: bool) -> void:
	if tap_detector:
		tap_detector.enabled = is_on


func _is_double_press(at: Vector2) -> bool:
	var is_quick: bool = _now() - _last_release_time <= config.double_press_time
	var is_close: bool = (
		at.distance_to(_last_release_position) <= config.double_press_distance * _screen_width()
	)
	return is_quick and is_close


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
