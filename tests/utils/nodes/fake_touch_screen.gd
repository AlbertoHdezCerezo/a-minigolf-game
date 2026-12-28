extends RefCounted
## Fingers on a pretend touch screen: sends touches to a viewport in its own pixels, as the
## engine does after stretching. The scene runner sends window pixels, which the headless window
## (64 px wide, stretched) scales up more than tenfold. Test helper.

var _viewport: Viewport
## Where each finger now down is, by index.
var _fingers: Dictionary[int, Vector2] = {}


func _init(viewport: Viewport) -> void:
	_viewport = viewport


func press(finger: int, at: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = at
	touch.pressed = true
	_fingers[finger] = at
	_viewport.push_input(touch, true)


func drag(finger: int, at: Vector2) -> void:
	var motion := InputEventScreenDrag.new()
	motion.index = finger
	motion.position = at
	motion.relative = at - _fingers[finger]
	_fingers[finger] = at
	_viewport.push_input(motion, true)


## Lifts [param finger] at [param at], where its last move only shows in the lift.
func release_at(finger: int, at: Vector2) -> void:
	_fingers[finger] = at
	release(finger)


## Lifts [param finger] where it last was.
func release(finger: int) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = _fingers[finger]
	_fingers.erase(finger)
	_viewport.push_input(touch, true)


## Lifts [param finger] as the system does when it takes the touch away.
func cancel(finger: int) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = _fingers[finger]
	touch.canceled = true
	_fingers.erase(finger)
	_viewport.push_input(touch, true)


func tap(finger: int, at: Vector2) -> void:
	press(finger, at)
	release(finger)
