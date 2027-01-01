class_name Glide
extends ParameterAnimation
## A parameter that goes to its target in a set time, along a curve, by itself: a fade, a press,
## a slide. Each new value is given to a method that shows it. ARC-01.
## [codeblock]
## var _grip := Glide.new(self, _show_grip, Tween.TRANS_SINE, Tween.EASE_OUT)
##
## _grip.animate_value(1.0, 0.2)       # from where it is, in 0.2 seconds
## _grip.animate_value(1.0)            # at once
## _grip.animate_value(1.0, 0.2, 0.0)  # always from the start
## [/codeblock]

## The curve it moves along. A change counts from the next move.
var transition: Tween.TransitionType
## Which end of the curve is slow. A change counts from the next move.
var easing: Tween.EaseType

# Its tween lives and pauses with this node.
var _node: Node
# Called with each new value, unless it is null.
var _show: Callable
var _tween: Tween


func _init(
	node: Node,
	show: Callable = Callable(),
	curve: Tween.TransitionType = Tween.TRANS_LINEAR,
	curve_easing: Tween.EaseType = Tween.EASE_IN_OUT
) -> void:
	_node = node
	_show = show
	transition = curve
	easing = curve_easing


## Takes it to [param to] in [param duration] seconds, or at once without a duration. It starts
## from where it is, or from [param from] when that is given.
func animate_value(to: float, duration: float = 0.0, from: float = value) -> void:
	if _tween:
		_tween.kill()
	target = to
	if duration <= 0.0 or is_equal_approx(from, to):
		_show_value(to)
		return
	value = from
	_tween = _node.create_tween().set_trans(transition).set_ease(easing)
	_tween.tween_method(_show_value, from, to, duration)


func is_moving() -> bool:
	return _tween != null and _tween.is_running()


func _show_value(at: float) -> void:
	value = at
	if not _show.is_null():
		_show.call(at)
