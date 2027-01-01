class_name ParameterSequence
extends ParameterAnimation
## A parameter that makes one move after another, each in a set time and after a wait if it needs
## one. A move eases out of whatever the parameter is doing, taking over the speed it has, and into
## its place: sent elsewhere halfway, it turns without a jolt. Its owner steps it. ARC-01.
## [codeblock]
## var _slide := ParameterSequence.new(1.0)
##
## _slide.animate_value(0.0, 0.6, 0.2)  # in 0.2 seconds, and for 0.6
## _slide.animate_value(1.0, 0.6, 2.0)  # and back, 2 seconds from now
## _slide.step(delta)                   # every frame, while it is_moving()
##
## _slide.cancel_waiting()              # forgets what waits; the move under way goes on
## _slide.animate_value(1.0)            # there at once, with nothing planned
## [/codeblock]

## How fast it moves, per second.
var velocity: float = 0.0

## The moves that wait for their time, in order.
var _waiting_moves: Array[_Move] = []
## The move under way, or null.
var _move: _Move


func _init(start: float) -> void:
	value = start
	target = start


## Plans a move to [param to] that starts [param wait] seconds from now and lasts
## [param duration]. Unlike in a [Glide], the moves already planned stay: this one takes over from
## the one under way when its time comes. Without a duration it is there at once instead, at rest
## and with nothing planned.
func animate_value(to: float, duration: float = 0.0, wait: float = 0.0) -> void:
	target = to
	if duration > 0.0:
		_waiting_moves.append(_Move.new(to, duration, wait))
		return
	_waiting_moves.clear()
	_move = null
	value = to
	velocity = 0.0


## Forgets the moves that wait. The one under way goes on.
func cancel_waiting() -> void:
	_waiting_moves.clear()
	target = _move.to if _move else value


## Whether it is moving or has a move planned.
func is_moving() -> bool:
	return _move != null or not _waiting_moves.is_empty()


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	for move: _Move in _waiting_moves:
		move.wait -= delta
	while not _waiting_moves.is_empty() and _waiting_moves[0].wait <= 0.0:
		_move = _waiting_moves.pop_front()
		_move.start(value, velocity)
	if _move == null:
		return
	_move.elapsed += delta
	if _move.elapsed >= _move.duration:
		value = _move.to
		velocity = 0.0
		_move = null
		return
	value = _move.get_value()
	velocity = _move.get_velocity()


## One move: a curve of the fifth degree that starts with the place and the speed the parameter
## had, and ends at rest.
class _Move:
	extends RefCounted
	var to: float
	var duration: float
	var wait: float
	var elapsed: float = 0.0
	var _from: float
	## The curve's factors of t, t³, t⁴ and t⁵, where t runs from 0 to 1.
	var _curve := Vector4.ZERO

	func _init(end: float, lasts: float, start_after: float) -> void:
		to = end
		duration = lasts
		wait = start_after

	func start(at: float, speed: float) -> void:
		_from = at
		var way: float = to - at
		var push: float = speed * duration
		_curve = Vector4(
			push, 10.0 * way - 6.0 * push, 8.0 * push - 15.0 * way, 6.0 * way - 3.0 * push
		)

	func get_value() -> float:
		var t: float = elapsed / duration
		return _from + t * (_curve.x + t * t * (_curve.y + t * (_curve.z + t * _curve.w)))

	func get_velocity() -> float:
		var t: float = elapsed / duration
		var slope: float = 3.0 * _curve.y + t * (4.0 * _curve.z + t * 5.0 * _curve.w)
		return (_curve.x + t * t * slope) / duration
