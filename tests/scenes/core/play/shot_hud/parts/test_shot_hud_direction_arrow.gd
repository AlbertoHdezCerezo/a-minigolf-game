extends "res://tests/scenes/core/play/shot_hud/parts/shot_hud_part_suite.gd"
## ShotHudDirectionArrow: hidden until the shot is armed, then starts on the circle, points where
## the ball goes and follows the pull; it pops in and out with a bounce. SHOT-05, ARC-13.

const ARROW_SCENE: PackedScene = preload(
	"res://scenes/core/play/shot_hud/parts/shot_hud_direction_arrow.tscn"
)


func test_the_arrow_does_not_show_until_the_shot_is_armed() -> void:
	var arrow: ShotHudPart = _add(ARROW_SCENE)

	arrow.show_aim(_unarmed)

	assert_float(_read(arrow, &"arrow_length")).is_equal(0.0)
	assert_float(_read(arrow, &"armed")).is_equal(0.0)


func test_the_armed_arrow_starts_on_the_circle_and_points_where_the_ball_goes() -> void:
	var arrow: ShotHudPart = _add(ARROW_SCENE)

	arrow.show_aim(_armed)

	var along: Vector3 = arrow.basis.x.normalized()
	var start: Vector3 = arrow.position - along * arrow.scale.x * 0.5
	assert_vector(along).is_equal_approx(Vector3(-0.6, 0.0, -0.8), _within())
	assert_vector(start).is_equal_approx(Vector3(-0.054, 0.0, -0.072), _within())
	assert_float(_read(arrow, &"arrow_length")).is_equal_approx(0.2, TOLERANCE)
	assert_float(_read(arrow, &"armed")).is_equal(1.0)


func test_the_arrows_length_follows_the_pull_while_armed() -> void:
	var arrow: ShotHudPart = _add(ARROW_SCENE)
	arrow.show_aim(_armed)

	_armed.arrow_length = 0.3
	arrow.show_aim(_armed)

	assert_float(_read(arrow, &"arrow_length")).is_equal_approx(0.3, TOLERANCE)


func test_the_arrow_shrinks_away_when_the_pull_goes_back_inside() -> void:
	var arrow: ShotHudPart = _add(ARROW_SCENE)
	arrow.show_aim(_armed)

	arrow.show_aim(_unarmed)

	assert_float(_read(arrow, &"arrow_length")).is_equal(0.0)


func test_the_arrows_pop_goes_from_nothing_to_its_length_bouncing_past_it() -> void:
	assert_float(ShotHudDirectionArrow.pop_scale(0.0, 1.7)).is_equal_approx(0.0, TOLERANCE)
	assert_float(ShotHudDirectionArrow.pop_scale(1.0, 1.7)).is_equal_approx(1.0, TOLERANCE)
	assert_float(ShotHudDirectionArrow.pop_scale(0.7, 1.7)).is_greater(1.0)
	assert_float(ShotHudDirectionArrow.pop_scale(0.7, 0.0)).is_less(1.0)
