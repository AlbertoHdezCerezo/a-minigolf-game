extends GdUnitTestSuite
## Shared by the suites of the shot HUD's parts: a look whose animation times are zero, so
## every change lands at once, a layout inside the cancel circle and one past it, and helpers
## to add a part and read what its shader was given. Test helper.

const TOLERANCE: float = 0.0001

var _config: ShotHudConfig
var _unarmed: ShotHudLayout
var _armed: ShotHudLayout


func before_test() -> void:
	_config = ShotHudConfig.new()
	_config.arm_blend_time = 0.0
	_config.arrow_pop_time = 0.0
	_config.wave_time = 0.0
	_config.gauge_ripple_time = 0.0
	_unarmed = _layout_of(Vector2(0.03, 0.04), false)
	_armed = _layout_of(Vector2(0.18, 0.24), true)


## Adds a part to the tree with the test's look applied.
func _add(scene: PackedScene) -> ShotHudPart:
	var part: ShotHudPart = auto_free(scene.instantiate())
	add_child(part)
	part.apply(_config)
	return part


## A layout for a pointer at `pointer`, on a circle 0.1 m wide, at half power when armed.
func _layout_of(pointer: Vector2, is_armed: bool) -> ShotHudLayout:
	var layout := ShotHudLayout.new()
	layout.is_armed = is_armed
	layout.cancel_radius = 0.1
	layout.pointer = pointer
	layout.pull_direction = pointer.normalized()
	layout.shot_direction = -layout.pull_direction
	layout.line_start = layout.pull_direction * 0.1
	layout.line_length = maxf(pointer.length() - 0.1, 0.0)
	layout.arrow_start = layout.shot_direction * 0.09
	layout.arrow_length = 0.2
	layout.arrow_max_length = 0.4
	layout.arc_sweep = PI if is_armed else 0.0
	return layout


func _read(part: ShotHudPart, parameter: StringName) -> float:
	var material: ShaderMaterial = part.material_override
	var value: float = material.get_shader_parameter(parameter)
	return value


func _within() -> Vector3:
	return Vector3(TOLERANCE, TOLERANCE, TOLERANCE)
