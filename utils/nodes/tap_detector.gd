class_name TapDetector
extends Node
## Reports a quick tap of two or more fingers: every finger lifted within
## [member InputConfig.tap_time] of the first press, none moved past
## [member InputConfig.tap_distance]. Watches touches without taking them, so drags still reach
## the DragInputRouter, which turns this off while a drag is taken.
## FLOW-03, DBG-01, ARC-11.

## A tap with [param finger_count] fingers, two or more.
signal tapped(finger_count: int)

## The fewest fingers of a tap: a single finger is a press.
const MIN_FINGERS: int = 2

## Tap time and distance.
@export var config: InputConfig
## Off, it reports no tap. It still follows the fingers, so a tap that was off when its first
## finger went down (one taking a drag) is reported if it is back on when the last lifts.
@export var enabled: bool = true

## Where each finger now down went down, by index.
var _starts: Dictionary[int, Vector2] = {}
var _most_fingers: int = 0
var _start_time: float = 0.0
var _can_be_tap: bool = false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_on_finger_down(touch.index, touch.position)
		else:
			_on_finger_up(touch.index, touch.canceled)
	elif event is InputEventScreenDrag:
		var motion := event as InputEventScreenDrag
		_on_finger_moved(motion.index, motion.position)


func _notification(what: int) -> void:
	# Turned off by a parent: the fingers it followed are forgotten.
	if what == NOTIFICATION_DISABLED:
		_starts.clear()
		_can_be_tap = false


## Seconds on a steady clock. A test double replaces it to control time.
func _now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0


func _on_finger_down(finger: int, at: Vector2) -> void:
	# Fingers counted long after the first press can't make a tap any more: their lift was
	# lost (outside the page) or they are held down, as in a long drag. Forget them, so they
	# don't spoil every later tap; a later lift of a forgotten finger is ignored.
	if not _starts.is_empty() and _now() - _start_time > config.tap_time:
		_starts.clear()
	if _starts.is_empty():
		_start_time = _now()
		_most_fingers = 0
		_can_be_tap = true
	_starts[finger] = at
	_most_fingers = maxi(_most_fingers, _starts.size())


func _on_finger_moved(finger: int, at: Vector2) -> void:
	if not _starts.has(finger):
		return
	if at.distance_to(_starts[finger]) > config.tap_distance * _screen_width():
		_can_be_tap = false


func _on_finger_up(finger: int, canceled: bool) -> void:
	if not _starts.has(finger):
		return
	_starts.erase(finger)
	if canceled:
		_can_be_tap = false
	if not _starts.is_empty():
		return
	var is_quick: bool = _now() - _start_time <= config.tap_time
	if enabled and _most_fingers >= MIN_FINGERS and _can_be_tap and is_quick:
		tapped.emit(_most_fingers)


func _screen_width() -> float:
	return get_viewport().get_visible_rect().size.x
