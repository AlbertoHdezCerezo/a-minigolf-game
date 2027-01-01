class_name Spring
extends ParameterAnimation
## A parameter that is pulled to its target like a weight on a spring: it can be sent elsewhere at
## any moment and never jumps. Damped fully it goes there without passing it; damped less, it
## swings around it before it settles. The step is worked out exactly, so it moves the same at
## any frame rate and after a long frame. Its owner steps it. ARC-01.
## [codeblock]
## var _lean := Spring.new(0.0, config.lean_rate, config.lean_damping)
##
## _lean.target = 1.0   # it follows
## _lean.step(delta)    # every frame, while it is_moving()
## [/codeblock]

## How fast it moves, per second.
var velocity: float = 0.0
## How fast it gets there: the larger, the stiffer.
var rate: float
## 1 never passes the target; the closer to 0, the longer it swings.
var damping: float


func _init(start: float, pull_rate: float, pull_damping: float = 1.0) -> void:
	value = start
	target = start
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


func animate_value(to: float) -> void:
	value = to
	target = to
	velocity = 0.0


func is_moving() -> bool:
	return not (is_equal_approx(value, target) and is_zero_approx(velocity))


## The name [method animate_value] had: the notebooks still use it.
func jump_to(at: float) -> void:
	animate_value(at)
