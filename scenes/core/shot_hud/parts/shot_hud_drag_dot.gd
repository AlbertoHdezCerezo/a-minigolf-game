class_name ShotHudDragDot
extends ShotHudPart
## The dot that follows the pointer, faint until the shot is armed. It dives into the ball on
## a release. SHOT-04, SHOT-08, ARC-13.


func dives() -> bool:
	return true


func _apply_look(config: ShotHudConfig) -> void:
	_material.set_shader_parameter(&"radius", config.dot_radius)
	_material.set_shader_parameter(&"opacity_idle", config.dot_opacity_idle)
	_material.set_shader_parameter(&"opacity_armed", config.dot_opacity_armed)


func _place(layout: ShotHudLayout) -> void:
	var diameter: float = _config.dot_radius * 2.0
	_place_quad(layout.pointer, Vector2(diameter, diameter), 0.0)
