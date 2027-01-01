class_name ShotHudCancelCircle
extends ShotHudPart
## The cancel circle: a thin ring at the cancel distance, faint until the shot is armed. Each
## time the pull crosses it, a wave starts where it crossed, runs round the ring and dies
## away. SHOT-04, ARC-13.

const WAVE_ANGLE: StringName = &"wave_angle"
const WAVE_PROGRESS: StringName = &"wave_progress"

## How far the wave has run: 0 where it starts, 1 gone.
var _wave := Glide.new(self, _show_wave)


func reset() -> void:
	super()
	_wave.animate_value(1.0)


func _apply_look(config: ShotHudConfig) -> void:
	_material.set_shader_parameter(&"width", config.circle_width)
	_material.set_shader_parameter(&"opacity_idle", config.circle_opacity_idle)
	_material.set_shader_parameter(&"opacity_armed", config.circle_opacity_armed)
	_material.set_shader_parameter(&"wave_height", config.wave_height)
	_material.set_shader_parameter(&"wave_ripples", config.wave_ripples)
	_material.set_shader_parameter(&"wave_travel", config.wave_travel)
	_material.set_shader_parameter(&"wave_falloff", config.wave_falloff)


func _place(layout: ShotHudLayout) -> void:
	var reach: float = layout.cancel_radius + _config.circle_width * 0.5 + _config.wave_height
	_place_quad(Vector2.ZERO, Vector2(reach, reach) * 2.0, 0.0)
	_material.set_shader_parameter(&"radius", layout.cancel_radius)


func _arm(layout: ShotHudLayout) -> void:
	super(layout)
	_start_wave(layout.pull_direction.angle())


## Starts the wave at [param angle] on the ring, where the pull crossed it.
func _start_wave(angle: float) -> void:
	_material.set_shader_parameter(WAVE_ANGLE, angle)
	_wave.animate_value(1.0, _config.wave_time, 0.0)


func _show_wave(progress: float) -> void:
	_material.set_shader_parameter(WAVE_PROGRESS, progress)
