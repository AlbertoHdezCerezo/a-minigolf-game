extends "res://tests/scenes/core/play/shot_hud/parts/shot_hud_part_suite.gd"
## ShotHudCancelCircle: a ring at the cancel distance, faint until the shot is armed and faint
## again when the pull goes back inside, with a wave that starts where the pull crossed it.
## SHOT-04, ARC-13.

const CIRCLE_SCENE: PackedScene = preload(
	"res://scenes/core/play/shot_hud/parts/shot_hud_cancel_circle.tscn"
)


func test_the_circle_is_faint_until_the_shot_is_armed() -> void:
	var circle: ShotHudPart = _add(CIRCLE_SCENE)

	circle.show_aim(_unarmed)
	var before: float = _read(circle, &"armed")
	circle.show_aim(_armed)

	assert_float(before).is_equal(0.0)
	assert_float(_read(circle, &"armed")).is_equal(1.0)
	assert_float(_read(circle, &"radius")).is_equal(0.1)
	assert_vector(circle.position).is_equal(Vector3.ZERO)


func test_the_circle_turns_faint_again_when_the_pull_goes_back_inside() -> void:
	var circle: ShotHudPart = _add(CIRCLE_SCENE)
	circle.show_aim(_armed)

	circle.show_aim(_unarmed)

	assert_float(_read(circle, &"armed")).is_equal(0.0)


func test_the_wave_starts_where_the_pull_crossed_the_circle() -> void:
	var circle: ShotHudPart = _add(CIRCLE_SCENE)
	circle.show_aim(_unarmed)

	circle.show_aim(_armed)

	assert_float(_read(circle, &"wave_angle")).is_equal_approx(Vector2(0.6, 0.8).angle(), TOLERANCE)
