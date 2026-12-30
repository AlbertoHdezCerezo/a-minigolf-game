extends "res://tests/scenes/core/play/shot_hud/parts/shot_hud_part_suite.gd"
## ShotHudPowerArc: runs from the arrow's base as far as the power. SHOT-06, ARC-13.

const ARC_SCENE: PackedScene = preload(
	"res://scenes/core/play/shot_hud/parts/shot_hud_power_arc.tscn"
)


func test_the_arc_runs_from_the_arrows_base_as_far_as_the_power() -> void:
	var arc: ShotHudPart = _add(ARC_SCENE)

	arc.show_aim(_armed)

	assert_vector(arc.basis.x.normalized()).is_equal_approx(Vector3(-0.6, 0.0, -0.8), _within())
	assert_vector(arc.position).is_equal(Vector3.ZERO)
	assert_float(_read(arc, &"sweep")).is_equal_approx(PI, TOLERANCE)
	assert_float(_read(arc, &"radius")).is_equal(0.1)
	assert_float(_read(arc, &"start_inset")).is_equal_approx(_config.arrow_width * 0.5, TOLERANCE)
