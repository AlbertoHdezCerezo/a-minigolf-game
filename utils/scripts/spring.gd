class_name Spring
extends RefCounted
## A number that is pulled to its target like a weight on a spring: it can be sent elsewhere at
## any moment and never jumps. Damped fully it goes there without passing it; damped less, it
## swings around it before it settles. The step is worked out exactly, so it moves the same at
## any frame rate and after a long frame. ARC-01.

## Where it is now.
var value: float
## How fast it moves, per second.
var velocity: float = 0.0
## Where it is going.
var target: float
## How fast it gets there: the larger, the stiffer.
var rate: float
## 1 never passes the target; the closer to 0, the longer it swings.
var damping: float


func _init(at: float, pull_rate: float, pull_damping: float = 1.0) -> void:
	value = at
	target = at
	rate = pull_rate
	damping = pull_damping


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	var offset: float = value - target
	var decay: float = exp(-minf(damping, 1.0) * rate * delta)
	if damping >= 1.0:
		var drift: float = (velocity + rate * offset) * delta
		value = target + (offset + drift) * decay
		velocity = (velocity - rate * drift) * decay
		return
	var swing: float = rate * sqrt(1.0 - damping * damping)
	var pull: float = damping * rate
	var cosine: float = cos(swing * delta)
	var sine: float = sin(swing * delta) / swing
	value = target + decay * (offset * cosine + (velocity + pull * offset) * sine)
	velocity = decay * (velocity * cosine - (pull * velocity + rate * rate * offset) * sine)


## Puts it at [param at], at rest.
func jump_to(at: float) -> void:
	value = at
	target = at
	velocity = 0.0
