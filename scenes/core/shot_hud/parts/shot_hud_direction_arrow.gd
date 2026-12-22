class_name ShotHudDirectionArrow
extends ShotHudPart
## The direction arrow: starts on the cancel circle and points where the ball will go. It pops
## in with a small bounce when the shot arms and shrinks away the same way when it disarms;
## in between, its tip mirrors the pointer, up to the max-power distance. SHOT-05, ARC-13.

## The quad is this many times the arrow's full length, and the pop never stretches further.
const MAX_POP: float = 1.5

## 0 hidden, 1 popped in.
var _pop: float = 0.0
var _length: float = 0.0
var _pop_tween: Tween


## Returns how long the arrow is, as a share of its length, [param progress] of the way
## through its pop: from 0 to 1, bouncing past 1 on the way by [param overshoot].
static func pop_scale(progress: float, overshoot: float) -> float:
	var left: float = progress - 1.0
	return 1.0 + (overshoot + 1.0) * left * left * left + overshoot * left * left


func reset() -> void:
	super()
	if _pop_tween != null:
		_pop_tween.kill()
	_set_pop(0.0)


func _apply_look(config: ShotHudConfig) -> void:
	_material.set_shader_parameter(&"shaft_width", config.arrow_width)
	_material.set_shader_parameter(
		&"head_size", Vector2(config.arrow_head_width, config.arrow_head_length)
	)


func _place(layout: ShotHudLayout) -> void:
	var size := Vector2(
		layout.arrow_max_length * MAX_POP, maxf(_config.arrow_head_width, _config.arrow_width)
	)
	_place_quad(
		layout.arrow_start + layout.shot_direction * size.x * 0.5,
		size,
		ShotHudLayout.yaw_of(layout.shot_direction)
	)
	_length = layout.arrow_length
	_set_pop(_pop)


## Pops instead of blending: the pop drives the shader's `armed` itself, so the base blend is
## left out on purpose.
func _arm(_layout: ShotHudLayout) -> void:
	if _pop_tween != null:
		_pop_tween.kill()
	var target: float = 1.0 if _is_armed else 0.0
	if _config.arrow_pop_time <= 0.0:
		_set_pop(target)
		return
	_pop_tween = create_tween()
	_pop_tween.tween_method(_set_pop, _pop, target, _config.arrow_pop_time)


func _set_pop(pop: float) -> void:
	_pop = pop
	var stretch: float = clampf(pop_scale(pop, _config.arrow_pop_overshoot), 0.0, MAX_POP)
	_material.set_shader_parameter(&"arrow_length", _length * stretch)
	_material.set_shader_parameter(ARMED, clampf(stretch, 0.0, 1.0))
