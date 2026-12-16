extends "res://tests/scenes/core/ball/test_ball_physics_suite.gd"
## BallPhysics against what stands in the ball's way: walls, ramps, a ledge and the cup.
## BALL-03, BALL-04, BALL-05, ARC-08.

# Bouncing off walls: BALL-03.


func test_a_ball_bounces_back_off_a_wall_with_less_speed() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 2.0))
	_hole.add_wall(Vector3(1.0, 0.1, 0.0), Vector3(0.1, 0.2, 2.0))
	await _hole_is_ready()
	_place_and_shoot(_on_floor(0.5), Vector3.RIGHT * 2.0)

	var speed_before: float = _step_until_impact()

	assert_float(speed_before).is_between(1.0, 2.0)
	assert_float(_impacts[0].speed).is_equal_approx(speed_before, 0.05)
	assert_bool(_impacts[0].is_landing).is_false()
	assert_vector(_impacts[0].normal).is_equal_approx(Vector3.LEFT, Vector3.ONE * TOLERANCE)
	assert_float(_motion.velocity.x).is_between(-speed_before + TOLERANCE, -0.3)


func test_a_harder_hit_bounces_back_harder() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 2.0))
	_hole.add_wall(Vector3(1.0, 0.1, 0.0), Vector3(0.1, 0.2, 2.0))
	await _hole_is_ready()

	_place_and_shoot(_on_floor(0.5), Vector3.RIGHT * 1.5)
	_step_until_impact()
	var soft_rebound: float = _motion.velocity.length()
	_place_and_shoot(_on_floor(0.5), Vector3.RIGHT * 3.0)
	_step_until_impact()
	var hard_rebound: float = _motion.velocity.length()

	assert_float(hard_rebound).is_greater(soft_rebound * 1.5)


func test_a_bank_wall_at_45_degrees_turns_the_ball_sideways() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 4.0))
	_hole.add_wall(Vector3(1.0, 0.1, 0.0), Vector3(0.1, 0.2, 2.0), 45.0)
	await _hole_is_ready()
	_place_and_shoot(_on_floor(0.5), Vector3.RIGHT * 2.0)

	var speed_before: float = _step_until_impact()

	var heading: Vector3 = _motion.velocity.normalized()
	assert_float(absf(heading.z)).is_greater(0.95)
	assert_float(_motion.velocity.length()).is_less(speed_before - TOLERANCE)


func test_a_ball_into_a_corner_comes_back_out_without_passing_through() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 4.0))
	_hole.add_wall(Vector3(1.05, 0.1, 0.0), Vector3(0.1, 0.2, 4.0))
	_hole.add_wall(Vector3(0.0, 0.1, 1.05), Vector3(4.0, 0.2, 0.1))
	await _hole_is_ready()
	_place_and_shoot(Vector3(0.5, _config.radius, 0.5), Vector3(3.0, 0.0, 3.0))

	var has_passed_through: bool = false
	for i: int in 30:
		_step(1)
		has_passed_through = (
			has_passed_through or maxf(_motion.position.x, _motion.position.z) > 1.0
		)

	assert_bool(has_passed_through).is_false()
	assert_float(_motion.velocity.x).is_less(-0.5)
	assert_float(_motion.velocity.z).is_less(-0.5)


# Ramps, jumps and landing: BALL-04.


func test_a_slow_ball_rolls_back_down_a_ramp() -> void:
	_add_ramp_up_to_a_ledge()
	await _hole_is_ready()

	var resting: Vector3 = _shoot_until_rest(_on_floor(-0.5), Vector3.RIGHT * 1.0)

	assert_float(resting.x).is_less(0.0)
	assert_float(resting.y).is_equal_approx(_config.radius, TOLERANCE)


func test_a_fast_ball_climbs_a_ramp() -> void:
	_add_ramp_up_to_a_ledge()
	await _hole_is_ready()

	var resting: Vector3 = _shoot_until_rest(_on_floor(-0.5), Vector3.RIGHT * 2.5)

	assert_float(resting.x).is_greater(0.6)
	assert_float(resting.y).is_equal_approx(0.15 + _config.radius, TOLERANCE)


func test_a_ball_slows_down_going_up_a_ramp_and_speeds_up_coming_down() -> void:
	_add_ramp_up_to_a_ledge()
	await _hole_is_ready()
	_place_and_shoot(_on_floor(-0.1), Vector3.RIGHT * 1.0)
	_step(12)
	var speed_on_the_way_up: float = _motion.velocity.length()

	_step(6)
	var is_slower_higher_up: bool = _motion.velocity.length() < speed_on_the_way_up
	while _motion.velocity.x > 0.0:
		_step(1)
	_step(6)
	var speed_on_the_way_down: float = _motion.velocity.length()
	_step(6)

	assert_bool(is_slower_higher_up).is_true()
	assert_float(_motion.velocity.length()).is_greater(speed_on_the_way_down)


func test_a_ball_off_an_edge_flies_lands_bounces_a_little_and_rolls_on() -> void:
	_hole.add_floor(Vector3(-1.0, 0.3, 0.0), Vector2(2.0, 2.0))
	_hole.add_floor(Vector3(2.0, 0.0, 0.0), Vector2(4.0, 2.0))
	await _hole_is_ready()
	_place_and_shoot(_on_floor(-0.5, 0.3), Vector3.RIGHT * 1.5)

	_step_until_impact()
	var landing_speed: float = _impacts[0].speed
	var landing: Vector3 = _motion.position
	var has_flown_before_landing: bool = landing.x > 0.2 and _impacts[0].is_landing
	var bounce_height: float = 0.0
	for i: int in MAX_STEPS:
		_step(1)
		bounce_height = maxf(bounce_height, _motion.position.y - landing.y)

	assert_bool(has_flown_before_landing).is_true()
	assert_float(landing_speed).is_greater(2.0)
	assert_float(bounce_height).is_between(0.005, 0.1)
	assert_bool(_motion.is_at_rest).is_true()
	assert_float(_motion.position.x).is_greater(landing.x + 0.3)
	assert_float(_motion.position.y).is_equal_approx(_config.radius, TOLERANCE)


# Dropping into the cup: BALL-05.


func test_a_slow_ball_drops_into_the_cup() -> void:
	_hole.add_cup_floor(Vector3.ZERO, 10.0, CUP_RADIUS, CUP_DEPTH)
	await _hole_is_ready()

	var resting: Vector3 = _shoot_until_rest(_on_floor(-0.5), Vector3.RIGHT * 1.2)

	assert_float(resting.y).is_less(-CUP_DEPTH * 0.5)
	assert_float(Vector2(resting.x, resting.z).length()).is_less(CUP_RADIUS)


func test_a_fast_ball_rolls_over_the_cup() -> void:
	_hole.add_cup_floor(Vector3.ZERO, 10.0, CUP_RADIUS, CUP_DEPTH)
	await _hole_is_ready()

	var resting: Vector3 = _shoot_until_rest(_on_floor(-0.5), Vector3.RIGHT * 3.0)

	assert_float(resting.x).is_greater(CUP_RADIUS + 0.1)
	assert_float(resting.y).is_equal_approx(_config.radius, TOLERANCE)


func test_a_fast_ball_knocks_on_the_far_rim_of_the_cup() -> void:
	_hole.add_cup_floor(Vector3.ZERO, 10.0, CUP_RADIUS, CUP_DEPTH)
	await _hole_is_ready()
	_place_and_shoot(_on_floor(-0.5), Vector3.RIGHT * 3.0)

	_step_until_impact()

	assert_bool(_impacts[0].is_landing).is_false()
	assert_float(_impacts[0].point.x).is_greater(0.0)
	assert_float(_impacts[0].normal.x).is_less(0.0)
	assert_float(_impacts[0].normal.y).is_greater(0.0)
