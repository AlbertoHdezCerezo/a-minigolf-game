class_name StripScroll
extends RefCounted
## Where the strip of photos stands, counted in photos: it follows a finger, goes on when it is
## flicked, and always settles with one in the middle. It knows how fast it goes, so the notes can
## wait until it has slowed down. FRONT-04, ARC-01.

## How fast the speed it tells follows its real one, per second.
const _SPEED_RATE: float = 14.0
## Slower than this, in photos per second, and nearer than this to its photo, it looks at rest.
const _STILL: float = 0.25
const _NEAR: float = 0.04

## How many photos there are.
var count: int = 0
## The photo in the middle, and how far past it.
var value: float:
	get:
		return _spring.value
## The photo it settles on.
var target: int:
	get:
		return roundi(_spring.target)
## How fast it goes, in photos per second, smoothed.
var speed: float = 0.0

var _config: SingleHolePageConfig
var _spring: Spring
var _is_held: bool = false
var _held_from: float = 0.0
var _last: float = 0.0


func _init(config: SingleHolePageConfig) -> void:
	_config = config
	_spring = Spring.new(0.0, config.settle_rate)


## A finger holds it.
func hold() -> void:
	_is_held = true
	_held_from = value


## The finger that holds it has gone [param photos] further. It gives a little past its ends.
func pull(photos: float) -> void:
	var at: float = _held_from + photos
	var end: float = _get_last()
	if at < 0.0:
		at *= _config.held_back
	elif at > end:
		at = end + (at - end) * _config.held_back
	_spring.value = at
	_spring.velocity = 0.0


## The finger lets go at [param velocity] photos per second: it goes on for a while, and settles.
func let_go(velocity: float) -> void:
	_is_held = false
	var thrown: float = clampf(
		velocity * _config.throw_time, -_config.throw_most, _config.throw_most
	)
	go_to(roundi(value + thrown))
	# No faster than settles without passing the photo.
	var most: float = maxf(_config.settle_rate * absf(_spring.target - value), 1.0)
	_spring.velocity = clampf(velocity, -most, most)


## Goes to the photo at [param index], or to the nearest there is.
func go_to(index: int) -> void:
	_is_held = false
	_spring.target = clampf(index, 0.0, _get_last())


## Stands at the photo at [param index] at once.
func jump_to(index: int) -> void:
	_is_held = false
	_spring.animate_value(clampf(index, 0.0, _get_last()))
	_last = value
	speed = 0.0


## Whether it is as good as at rest on a photo, with no finger on it.
func is_settled() -> bool:
	return not _is_held and speed < _STILL and absf(_spring.target - value) < _NEAR


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	if not _is_held:
		_spring.step(delta)
	if delta <= 0.0:
		return
	var now: float = absf(value - _last) / delta
	speed += (now - speed) * (1.0 - exp(-_SPEED_RATE * delta))
	_last = value


func _get_last() -> float:
	return maxf(count - 1, 0.0)
