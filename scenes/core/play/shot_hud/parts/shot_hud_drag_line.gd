class_name ShotHudDragLine
extends ShotHudPart
## The dashed line from the cancel circle to the dot, shown once the shot is armed. Its
## square dashes move toward the ball on the shader's own clock. It shortens with the dot's
## dive on a release. SHOT-04, SHOT-08, ARC-13.


func dives() -> bool:
	return true


func _apply_look(config: ShotHudConfig) -> void:
	_material.set_shader_parameter(&"line_opacity", config.line_opacity)
	_material.set_shader_parameter(&"dash_length", config.dash_length)
	_material.set_shader_parameter(&"dash_gap", config.dash_gap)
	_material.set_shader_parameter(&"flow_speed", config.dash_flow_speed)


func _place(layout: ShotHudLayout) -> void:
	_place_quad(
		layout.line_start + layout.pull_direction * layout.line_length * 0.5,
		Vector2(layout.line_length, _config.line_width),
		ShotHudLayout.yaw_of(layout.pull_direction)
	)
