extends "res://tests/scenes/core/ball/test_ball_physics_suite.gd"
## BallPhysics on floors: shots fired without a screen on small pieces of a hole built in code,
## checked by where the ball goes. Rolling and slowing down, joins, live tuning and repeating
## exactly. BALL-01, BALL-02, ARC-01, ARC-08, DBG-01.


func test_a_soft_shot_stops_sooner_than_a_strong_one() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(10.0, 2.0))
	await _hole_is_ready()

	var soft: float = _shoot_until_rest(_on_floor(-4.0), Vector3.RIGHT * 0.5).x + 4.0
	var strong: float = _shoot_until_rest(_on_floor(-4.0), Vector3.RIGHT * 2.0).x + 4.0

	assert_float(soft).is_between(0.05, 0.5)
	assert_float(strong).is_between(1.5, 6.0)


func test_a_rolling_ball_only_slows_down_on_flat_ground() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(10.0, 2.0))
	await _hole_is_ready()
	_place_and_shoot(_on_floor(-4.0), Vector3.RIGHT * 2.0)

	var has_sped_up: bool = false
	for i: int in MAX_STEPS:
		var speed_before: float = _motion.velocity.length()
		_step(1)
		has_sped_up = has_sped_up or _motion.velocity.length() > speed_before + TOLERANCE

	assert_bool(has_sped_up).is_false()
	assert_bool(_motion.is_at_rest).is_true()


func test_a_changed_setting_applies_to_a_ball_already_rolling() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(10.0, 2.0))
	await _hole_is_ready()
	var untouched: float = _shoot_until_rest(_on_floor(-4.0), Vector3.RIGHT * 2.0).x
	_place_and_shoot(_on_floor(-4.0), Vector3.RIGHT * 2.0)
	_step(10)

	_config.set_value(&"rolling_resistance", _config.rolling_resistance * 3.0)
	_step_until_rest()

	assert_float(_motion.position.x).is_less(untouched - 0.5)


func test_a_roll_across_the_joins_of_a_floor_never_turns_or_hops() -> void:
	_hole.add_triangle_floor(Vector3.ZERO, 4.0, 40)
	for tile: int in 4:
		_hole.add_floor(Vector3(2.5 + tile, 0.0, 0.0), Vector2(1.0, 4.0))
	await _hole_is_ready()
	var direction: Vector3 = Vector3(1.0, 0.0, 0.13).normalized()
	_place_and_shoot(_on_floor(-1.8), direction * 3.0)

	var has_hopped: bool = false
	var has_turned: bool = false
	var impact_count: int = 0
	for i: int in MAX_STEPS:
		_step(1)
		impact_count += _impacts.size()
		has_hopped = has_hopped or absf(_motion.position.y - _config.radius) > HOP_TOLERANCE
		has_turned = has_turned or _motion.velocity.cross(direction).length() > TOLERANCE

	assert_bool(has_hopped).is_false()
	assert_bool(has_turned).is_false()
	assert_int(impact_count).is_equal(0)
	assert_float(_motion.position.x).is_greater(2.0)


func test_a_roll_across_slightly_uneven_joins_stays_on_the_ground_and_on_course() -> void:
	for tile: int in 12:
		_hole.add_floor(Vector3(tile * 0.5, UNEVEN_HEIGHTS[tile % 4], 0.0), Vector2(0.5, 4.0))
	await _hole_is_ready()
	var direction: Vector3 = Vector3(1.0, 0.0, 0.13).normalized()

	var has_left_the_ground: bool = false
	var has_turned: bool = false
	var impact_count: int = 0
	for speed: float in [0.8, 1.7, 3.0]:
		_place_and_shoot(_on_floor(0.0), direction * speed)
		while not _motion.is_at_rest:
			_step(1)
			impact_count += _impacts.size()
			has_left_the_ground = has_left_the_ground or not _motion.is_grounded
			has_turned = has_turned or _motion.velocity.cross(direction).length() > TOLERANCE

	assert_bool(has_left_the_ground).is_false()
	assert_bool(has_turned).is_false()
	assert_int(impact_count).is_equal(0)


func test_shots_in_every_direction_stay_on_a_floor_of_thin_triangles() -> void:
	_hole.add_cup_floor(Vector3.ZERO, 10.0, CUP_RADIUS, CUP_DEPTH)
	await _hole_is_ready()

	var shots_off_the_ground: int = 0
	for shot: int in THIN_TRIANGLE_SHOTS:
		var angle: float = TAU * shot / THIN_TRIANGLE_SHOTS
		var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var along: Vector3 = Vector3(-sin(angle), 0.0, cos(angle))
		_place_and_shoot(outward * 0.6 + Vector3.UP * _config.radius, along * 1.5)
		var has_left_the_ground: bool = false
		while not _motion.is_at_rest and not has_left_the_ground:
			_step(1)
			has_left_the_ground = (
				not _motion.is_grounded or absf(_motion.position.y - _config.radius) > HOP_TOLERANCE
			)
		shots_off_the_ground += int(has_left_the_ground)

	assert_int(shots_off_the_ground).is_equal(0)


func test_the_same_shot_gives_exactly_the_same_result_every_time() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 4.0))
	_hole.add_wall(Vector3(1.0, 0.1, 0.0), Vector3(0.1, 0.2, 2.0), 45.0)
	_hole.add_wall(Vector3(1.0, 0.1, 1.5), Vector3(4.0, 0.2, 0.1))
	_hole.add_ramp(Vector3(-1.5, 0.0, 0.0), 0.5, 0.15, 4.0)
	await _hole_is_ready()
	var shot: Vector3 = Vector3(2.5, 0.0, 0.2)

	var first: Vector3 = _shoot_until_rest(_on_floor(0.0), shot)
	var second: Vector3 = _shoot_until_rest(_on_floor(0.0), shot)

	assert_vector(second).is_equal(first)
	assert_float(first.distance_to(_on_floor(0.0))).is_greater(0.5)
