extends "res://tests/scenes/core/ball/test_ball_physics_suite.gd"
## BallPhysics and the rest rule: the ball is at rest only after staying still for a short
## moment. BALL-10, ARC-08.


func test_a_ball_is_at_rest_only_after_staying_still_for_the_rest_time() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 2.0))
	await _hole_is_ready()
	_place_and_shoot(_on_floor(0.0), Vector3.RIGHT * 0.5)
	while _motion.velocity != Vector3.ZERO:
		_step(1)

	var was_at_rest_when_it_stopped: bool = _motion.is_at_rest
	var time_until_rest: float = _step_until_rest() * STEP

	assert_bool(was_at_rest_when_it_stopped).is_false()
	assert_float(time_until_rest).is_between(_config.rest_time * 0.5, _config.rest_time)


func test_a_ball_is_never_at_rest_at_the_top_of_a_failed_climb() -> void:
	_add_ramp_up_to_a_ledge()
	await _hole_is_ready()
	_place_and_shoot(_on_floor(-0.1), Vector3.RIGHT * 1.0)

	var has_paused_on_the_ramp: bool = false
	var has_rested_on_the_ramp: bool = false
	for i: int in MAX_STEPS:
		_step(1)
		var is_on_the_ramp: bool = _motion.position.y > _config.radius + 0.01
		has_paused_on_the_ramp = (
			has_paused_on_the_ramp or (is_on_the_ramp and _motion.velocity.length() < 0.1)
		)
		has_rested_on_the_ramp = has_rested_on_the_ramp or (is_on_the_ramp and _motion.is_at_rest)

	assert_bool(has_paused_on_the_ramp).is_true()
	assert_bool(has_rested_on_the_ramp).is_false()
	assert_bool(_motion.is_at_rest).is_true()


func test_a_ball_held_by_a_wall_at_the_foot_of_a_ramp_comes_to_rest() -> void:
	_hole.add_ramp(Vector3.ZERO, 0.5, 0.15, 2.0)
	_hole.add_wall(Vector3(-0.05, 0.1, 0.0), Vector3(0.1, 0.4, 2.0))
	await _hole_is_ready()
	_place_and_shoot(Vector3(0.3, 0.09 + _config.radius, 0.0), Vector3.LEFT * 1.0)

	var impact_count: int = 0
	for i: int in MAX_STEPS:
		_step(1)
		impact_count += _impacts.size()

	assert_bool(_motion.is_at_rest).is_true()
	assert_float(_motion.position.x).is_between(0.0, 0.1)
	assert_int(impact_count).is_between(1, 20)


func test_a_ball_in_a_dip_between_two_ramps_comes_to_rest() -> void:
	_hole.add_ramp(Vector3.ZERO, 0.5, 0.15, 2.0)
	_hole.add_ramp(Vector3.ZERO, -0.5, 0.15, 2.0)
	await _hole_is_ready()
	_place_and_shoot(Vector3(0.3, 0.09 + _config.radius, 0.0), Vector3.LEFT * 0.5)

	_step(MAX_STEPS)

	assert_bool(_motion.is_at_rest).is_true()
	assert_float(absf(_motion.position.x)).is_less(0.05)


func test_a_ball_at_rest_does_not_move() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 2.0))
	await _hole_is_ready()
	_motion.rest_at(_on_floor(0.0))

	_step(30)

	assert_vector(_motion.position).is_equal(_on_floor(0.0))
	assert_bool(_motion.is_at_rest).is_true()


func test_a_ball_stuck_in_a_gap_narrower_than_itself_comes_to_rest() -> void:
	_hole.add_floor(Vector3(-1.0, 0.0, 0.0), Vector2(2.0, 2.0))
	_hole.add_floor(Vector3(1.03, 0.0, 0.0), Vector2(2.0, 2.0))
	await _hole_is_ready()
	_place_and_shoot(_on_floor(-0.3), Vector3.RIGHT * 1.0)

	_step(MAX_STEPS)

	assert_bool(_motion.is_at_rest).is_true()
	assert_float(_motion.position.x).is_between(0.0, 0.03)
