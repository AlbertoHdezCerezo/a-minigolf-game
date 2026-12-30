extends GdUnitTestSuite
## ShotHudLayout: where the parts of the HUD go for an aim. Unarmed inside the circle; past it
## the line starts on the circle, the arrow's tip mirrors the pointer up to a cap, and the arc runs
## from nothing to a full turn. A dive moves the pointer to the ball and shortens the line.
## The start gauge sits where the finger went down, hidden when that is close to the ball.
## SHOT-04, SHOT-05, SHOT-06, SHOT-08, SHOT-09, ARC-13.

const TOLERANCE: float = 0.0001

var _layout: ShotHudLayout
var _shot_config: ShotConfig
var _config: ShotHudConfig


func before_test() -> void:
	_layout = ShotHudLayout.new()
	_shot_config = ShotConfig.new()
	_shot_config.cancel_distance = 0.1
	_shot_config.max_power_distance = 0.5
	_shot_config.power_exponent = 1.0
	_config = ShotHudConfig.new()
	_config.arc_width = 0.01


func test_a_pull_inside_the_circle_is_not_armed_and_has_no_line_or_arc() -> void:
	_layout.update(_aim(Vector3(0.03, 0.0, 0.04)), _shot_config, _config)

	assert_bool(_layout.is_armed).is_false()
	assert_float(_layout.line_length).is_equal(0.0)
	assert_float(_layout.arc_sweep).is_equal(0.0)


func test_the_pointer_is_where_the_pull_ends_on_the_balls_plane() -> void:
	_layout.update(_aim(Vector3(0.18, 0.0, 0.24)), _shot_config, _config)

	assert_bool(_layout.is_armed).is_true()
	assert_vector(_layout.pointer).is_equal_approx(Vector2(0.18, 0.24), _within())
	assert_vector(_layout.pull_direction).is_equal_approx(Vector2(0.6, 0.8), _within())
	assert_vector(_layout.shot_direction).is_equal_approx(Vector2(-0.6, -0.8), _within())


func test_the_line_runs_from_the_circle_on_the_pointers_side_to_the_pointer() -> void:
	_layout.update(_aim(Vector3(0.18, 0.0, 0.24)), _shot_config, _config)

	assert_float(_layout.cancel_radius).is_equal(0.1)
	assert_vector(_layout.line_start).is_equal_approx(Vector2(0.06, 0.08), _within())
	assert_float(_layout.line_length).is_equal_approx(0.2, TOLERANCE)


func test_the_arrow_starts_on_the_inner_edge_of_the_arc_on_the_shots_side() -> void:
	_layout.update(_aim(Vector3(0.18, 0.0, 0.24)), _shot_config, _config)

	assert_vector(_layout.arrow_start).is_equal_approx(Vector2(-0.6, -0.8) * 0.095, _within())


func test_the_arrows_tip_is_as_far_from_the_ball_as_the_pointer() -> void:
	_layout.update(_aim(Vector3(0.18, 0.0, 0.24)), _shot_config, _config)

	var tip: Vector2 = _layout.arrow_start + _layout.shot_direction * _layout.arrow_length

	assert_vector(tip).is_equal_approx(Vector2(-0.18, -0.24), _within())


func test_the_arrow_is_barely_there_at_the_cancel_distance() -> void:
	_layout.update(_aim(Vector3(0.1, 0.0, 0.0)), _shot_config, _config)

	assert_float(_layout.arrow_length).is_equal_approx(0.005, TOLERANCE)


func test_the_dot_stops_at_the_max_power_distance() -> void:
	_layout.update(_aim(Vector3(2.0, 0.0, 0.0)), _shot_config, _config)

	assert_vector(_layout.pointer).is_equal_approx(Vector2(0.5, 0.0), _within())
	assert_float(_layout.line_length).is_equal_approx(0.4, TOLERANCE)


func test_the_arrow_stops_growing_at_the_max_power_distance() -> void:
	_layout.update(_aim(Vector3(0.5, 0.0, 0.0)), _shot_config, _config)
	var at_full_power: float = _layout.arrow_length

	_layout.update(_aim(Vector3(2.0, 0.0, 0.0)), _shot_config, _config)

	assert_float(at_full_power).is_equal_approx(0.405, TOLERANCE)
	assert_float(_layout.arrow_length).is_equal_approx(0.405, TOLERANCE)
	assert_float(_layout.arrow_max_length).is_equal_approx(0.405, TOLERANCE)


func test_the_arc_covers_half_the_circle_at_half_power() -> void:
	_layout.update(_aim(Vector3(0.0, 0.0, 0.3)), _shot_config, _config)

	assert_float(_layout.arc_sweep).is_equal_approx(PI, TOLERANCE)


func test_the_arc_closes_into_a_full_turn_at_full_power_and_beyond() -> void:
	_layout.update(_aim(Vector3(0.0, 0.0, 0.9)), _shot_config, _config)

	assert_float(_layout.arc_sweep).is_equal_approx(TAU, TOLERANCE)


func test_a_pointer_on_the_ball_still_has_a_direction() -> void:
	_layout.update(_aim(Vector3.ZERO), _shot_config, _config)

	assert_vector(_layout.pull_direction).is_equal(Vector2.RIGHT)
	assert_vector(_layout.shot_direction).is_equal(Vector2.LEFT)


func test_the_yaw_of_a_direction_turns_a_parts_local_x_along_it() -> void:
	var direction := Vector2(-0.6, 0.8)

	var turned: Vector3 = Basis(Vector3.UP, ShotHudLayout.yaw_of(direction)) * Vector3.RIGHT

	assert_vector(turned).is_equal_approx(
		Vector3(-0.6, 0.0, 0.8), Vector3(TOLERANCE, TOLERANCE, TOLERANCE)
	)


func test_a_dive_moves_the_pointer_to_the_ball_and_shortens_the_line() -> void:
	_layout.update(_aim(Vector3(0.3, 0.0, 0.0)), _shot_config, _config)
	var released_at: Vector2 = _layout.pointer

	_layout.dive_to(released_at, 0.5)

	assert_vector(_layout.pointer).is_equal_approx(Vector2(0.15, 0.0), _within())
	assert_float(_layout.line_length).is_equal_approx(0.05, TOLERANCE)

	_layout.dive_to(released_at, 1.0)

	assert_vector(_layout.pointer).is_equal_approx(Vector2.ZERO, _within())
	assert_float(_layout.line_length).is_equal(0.0)


func test_the_gauge_is_where_the_finger_went_down_from_the_ball() -> void:
	var aim: AimData = _aim(Vector3(0.2, 0.0, 0.0))
	aim.ball_position = Vector3(1.0, 0.5, 2.0)
	aim.anchor_position = Vector3(1.3, 0.5, 1.6)

	_layout.update(aim, _shot_config, _config)

	assert_vector(_layout.anchor).is_equal_approx(Vector2(0.3, -0.4), _within())
	assert_float(_layout.max_power_radius).is_equal(0.5)


func test_the_gauge_shows_when_the_drag_starts_far_from_the_ball() -> void:
	_config.gauge_hide_distance = 0.4
	var aim: AimData = _aim(Vector3(0.2, 0.0, 0.0))
	aim.anchor_position = Vector3(0.3, 0.0, -0.4)

	_layout.update(aim, _shot_config, _config)

	assert_bool(_layout.is_anchor_shown).is_true()


func test_the_gauge_is_hidden_when_the_drag_starts_close_to_the_ball() -> void:
	_config.gauge_hide_distance = 0.6
	var aim: AimData = _aim(Vector3(0.2, 0.0, 0.0))
	aim.anchor_position = Vector3(0.3, 0.0, -0.4)

	_layout.update(aim, _shot_config, _config)

	assert_bool(_layout.is_anchor_shown).is_false()


func test_a_pull_short_of_the_max_power_distance_is_not_at_full_power() -> void:
	_layout.update(_aim(Vector3(0.49, 0.0, 0.0)), _shot_config, _config)

	assert_bool(_layout.is_full_power).is_false()


func test_a_pull_at_the_max_power_distance_or_past_it_is_at_full_power() -> void:
	_layout.update(_aim(Vector3(0.5, 0.0, 0.0)), _shot_config, _config)
	assert_bool(_layout.is_full_power).is_true()

	_layout.update(_aim(Vector3(0.0, 0.0, 2.0)), _shot_config, _config)
	assert_bool(_layout.is_full_power).is_true()


## The aim of a pull of `pull` metres from the ball, as the ShotController fills it in.
func _aim(pull: Vector3) -> AimData:
	var aim := AimData.new()
	aim.config = _shot_config
	aim.pull = pull
	return aim


func _within() -> Vector2:
	return Vector2(TOLERANCE, TOLERANCE)
