class_name PlannedMove
extends RefCounted
## A number that moves to a place in a given time, now or after a wait. It eases out of
## whatever it is doing, taking over the speed it has, and into its place: sent elsewhere
## halfway, it turns without a jolt. Several moves can be planned, one after another.

## Where it is now.
var value: float
## How fast it moves, per second.
var velocity: float = 0.0
## Where the last move planned ends.
var target: float

## The moves that wait for their time, in order.
var _waiting: Array[_Leg] = []
## The move under way, or null.
var _leg: _Leg


func _init(at: float) -> void:
	value = at
	target = at


## Plans a move to [param to] that starts in [param wait] seconds and lasts [param time].
func send(to: float, wait: float, time: float) -> void:
	_waiting.append(_Leg.new(to, wait, time))
	target = to


## Forgets the moves that wait. The one under way goes on.
func clear() -> void:
	_waiting.clear()
	target = _leg.to if _leg else value


## Puts it at [param at], at rest, with nothing planned.
func hold(at: float) -> void:
	_waiting.clear()
	_leg = null
	value = at
	target = at
	velocity = 0.0


## Whether it is moving or has a move planned.
func is_moving() -> bool:
	return _leg != null or not _waiting.is_empty()


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	for leg: _Leg in _waiting:
		leg.wait -= delta
	while not _waiting.is_empty() and _waiting[0].wait <= 0.0:
		_leg = _waiting.pop_front()
		_leg.start(value, velocity)
	if _leg == null:
		return
	_leg.elapsed += delta
	if _leg.elapsed >= _leg.time:
		value = _leg.to
		velocity = 0.0
		_leg = null
		return
	value = _leg.get_value()
	velocity = _leg.get_velocity()


## One move: a curve of the fifth degree that starts with the place and the speed the number
## had, and ends at rest.
class _Leg:
	extends RefCounted
	var to: float
	var wait: float
	var time: float
	var elapsed: float = 0.0
	var _from: float
	## The curve's factors of t, t³, t⁴ and t⁵, where t runs from 0 to 1.
	var _factors := Vector4.ZERO

	func _init(end: float, start_after: float, lasts: float) -> void:
		to = end
		wait = start_after
		time = lasts

	func start(at: float, speed: float) -> void:
		_from = at
		var way: float = to - at
		var push: float = speed * time
		_factors = Vector4(
			push, 10.0 * way - 6.0 * push, 8.0 * push - 15.0 * way, 6.0 * way - 3.0 * push
		)

	func get_value() -> float:
		var t: float = elapsed / time
		return _from + t * (_factors.x + t * t * (_factors.y + t * (_factors.z + t * _factors.w)))

	func get_velocity() -> float:
		var t: float = elapsed / time
		var slope: float = 3.0 * _factors.y + t * (4.0 * _factors.z + t * 5.0 * _factors.w)
		return (_factors.x + t * t * slope) / time
