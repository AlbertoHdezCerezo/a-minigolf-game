class_name ShotHudPowerArc
extends ShotHudPart
## The power arc: a thick stroke along the cancel circle, shown once the shot is armed. It
## starts at the arrow's base, runs clockwise seen from above as power grows, and closes into
## a full circle at full power. Flat start, flush with the arrow's side; round tip. SHOT-06,
## ARC-13.


func _apply_look(config: ShotHudConfig) -> void:
	_material.set_shader_parameter(&"width", config.arc_width)
	_material.set_shader_parameter(&"start_inset", config.arrow_width * 0.5)


func _place(layout: ShotHudLayout) -> void:
	var reach: float = layout.cancel_radius + _config.arc_width
	_place_quad(
		Vector2.ZERO, Vector2(reach, reach) * 2.0, ShotHudLayout.yaw_of(layout.shot_direction)
	)
	_material.set_shader_parameter(&"radius", layout.cancel_radius)
	_material.set_shader_parameter(&"sweep", layout.arc_sweep)
