class_name ShotHudStartGauge
extends ShotHudPart
## The start gauge: marks where the finger went down, with a filled circle for the cancel
## distance, a dotted ring for the max-power distance and a dot at its centre, flat to the
## screen and a little smaller than the distances it stands for. The fill fades
## and a ripple runs outwards when the pull leaves the circle, and back when it returns; the
## outer ring turns solid and pulses once at full power. Hidden when the drag started close to
## the ball. SHOT-09, ARC-13.

const FULL: StringName = &"full"
const RIPPLE_PROGRESS: StringName = &"ripple_progress"
const RIPPLE_DIRECTION: StringName = &"ripple_direction"
const PULSE_PROGRESS: StringName = &"pulse_progress"

## Whether the drag started far enough from the ball for the gauge to show.
var _is_shown: bool = false
## The HUD's fade, kept to apply once the gauge shows.
var _hud_opacity: float = 0.0
var _is_full: bool = false
## 0 dotted, 1 solid: what the shader's `full` is now.
var _full_amount: float = 0.0
var _full_tween: Tween
var _ripple_tween: Tween
var _pulse_tween: Tween


func reset() -> void:
	super()
	_is_full = false
	for tween: Tween in [_full_tween, _ripple_tween, _pulse_tween]:
		if tween != null:
			tween.kill()
	_set_full(0.0)
	_material.set_shader_parameter(RIPPLE_PROGRESS, 1.0)
	_material.set_shader_parameter(PULSE_PROGRESS, 1.0)


func set_opacity(opacity: float) -> void:
	_hud_opacity = opacity
	super(opacity if _is_shown else 0.0)


func _apply_look(config: ShotHudConfig) -> void:
	_material.set_shader_parameter(&"area_opacity", config.gauge_area_opacity)
	_material.set_shader_parameter(&"ring_width", config.circle_width)
	_material.set_shader_parameter(&"ring_opacity_idle", config.gauge_ring_opacity_idle)
	_material.set_shader_parameter(&"ring_opacity_armed", config.gauge_ring_opacity_armed)
	_material.set_shader_parameter(&"ripple_travel", config.gauge_ripple_travel)
	_material.set_shader_parameter(&"power_ring_width", config.gauge_power_ring_width)
	_material.set_shader_parameter(&"power_dot_spacing", config.gauge_power_dot_spacing)
	_material.set_shader_parameter(&"power_ring_opacity", config.gauge_power_ring_opacity)
	_material.set_shader_parameter(&"power_ring_opacity_full", config.gauge_power_ring_opacity_full)
	_material.set_shader_parameter(&"dot_radius", config.dot_radius)


func _place(layout: ShotHudLayout) -> void:
	var max_power_radius: float = layout.max_power_radius * _config.gauge_scale
	var reach: float = (
		max_power_radius + _config.gauge_power_ring_width * 0.5 + _config.gauge_ripple_travel
	)
	_place_quad(layout.anchor, Vector2(reach, reach) * 2.0, 0.0)
	_material.set_shader_parameter(&"cancel_radius", layout.cancel_radius * _config.gauge_scale)
	_material.set_shader_parameter(&"max_power_radius", max_power_radius)
	if layout.is_anchor_shown != _is_shown:
		_is_shown = layout.is_anchor_shown
		set_opacity(_hud_opacity)
	if layout.is_full_power != _is_full:
		_is_full = layout.is_full_power
		_blend_full_to(1.0 if _is_full else 0.0)
		if _is_full:
			_pulse_tween = _run(_pulse_tween, PULSE_PROGRESS, _config.gauge_ripple_time)


func _arm(layout: ShotHudLayout) -> void:
	super(layout)
	# Outwards as the pull leaves the cancel area, inwards as it comes back.
	_material.set_shader_parameter(RIPPLE_DIRECTION, 1.0 if _is_armed else -1.0)
	_ripple_tween = _run(_ripple_tween, RIPPLE_PROGRESS, _config.gauge_ripple_time)


## Runs the shader's [param progress] from 0 to 1 over [param time] seconds, in place of
## [param running]. Returns the tween that does it, null when it lands at once.
func _run(running: Tween, progress: StringName, time: float) -> Tween:
	if running != null:
		running.kill()
	if time <= 0.0:
		_material.set_shader_parameter(progress, 1.0)
		return null
	var tween: Tween = create_tween()
	tween.tween_method(_set_progress.bind(progress), 0.0, 1.0, time)
	return tween


## Sets the shader's [param progress] to [param value]: a bound argument comes last.
func _set_progress(value: float, progress: StringName) -> void:
	_material.set_shader_parameter(progress, value)


func _blend_full_to(target: float) -> void:
	if _full_tween != null:
		_full_tween.kill()
	if _config.arm_blend_time <= 0.0:
		_set_full(target)
		return
	_full_tween = create_tween()
	_full_tween.tween_method(_set_full, _full_amount, target, _config.arm_blend_time)


func _set_full(amount: float) -> void:
	_full_amount = amount
	_material.set_shader_parameter(FULL, amount)
