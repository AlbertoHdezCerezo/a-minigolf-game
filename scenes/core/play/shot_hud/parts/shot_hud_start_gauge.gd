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
var _full := Glide.new(self, _show_full)
## How far the ripple has run: 0 where it starts, 1 gone.
var _ripple := Glide.new(self, _show_ripple)
## How far the pulse has run: 0 where it starts, 1 gone.
var _pulse := Glide.new(self, _show_pulse)


func reset() -> void:
	super()
	_is_full = false
	_full.animate_value(0.0)
	_ripple.animate_value(1.0)
	_pulse.animate_value(1.0)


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
		_full.animate_value(1.0 if _is_full else 0.0, _config.arm_blend_time)
		if _is_full:
			_pulse.animate_value(1.0, _config.gauge_ripple_time, 0.0)


func _arm(layout: ShotHudLayout) -> void:
	super(layout)
	# Outwards as the pull leaves the cancel area, inwards as it comes back.
	_material.set_shader_parameter(RIPPLE_DIRECTION, 1.0 if _is_armed else -1.0)
	_ripple.animate_value(1.0, _config.gauge_ripple_time, 0.0)


func _show_ripple(progress: float) -> void:
	_material.set_shader_parameter(RIPPLE_PROGRESS, progress)


func _show_pulse(progress: float) -> void:
	_material.set_shader_parameter(PULSE_PROGRESS, progress)


func _show_full(amount: float) -> void:
	_material.set_shader_parameter(FULL, amount)
