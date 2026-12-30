extends GdUnitTestSuite
## Ball: shots fired without a screen at the Ball scene, on small pieces of a hole built in
## code, checked by where the ball goes and what it signals. These guard what is ours, Ball's
## code and the tuning of the engine for a small ball, not the engine's physics. BALL-01,
## BALL-02, BALL-03, BALL-04, BALL-05, BALL-07, BALL-10, ARC-01, ARC-08, ARC-09, DBG-01.

const Fixture := preload("res://tests/scenes/core/world/ball/test_ball_fixture.gd")
const BALL_SCENE: PackedScene = preload("res://scenes/core/world/ball/ball.tscn")
## How much faster than real time the shots of these tests run. Godot stretches each physics
## step by the time scale, so the steps per second go up by the same factor: a step stays 1/60 s.
const TIME_SCALE: int = 20
const ROLLING_RESISTANCE: float = 0.08
const STEPS_PER_SECOND: int = 60
## Long enough for any shot of these tests to finish.
const MAX_STEPS: int = 1200
const TOLERANCE: float = 0.001
## The ball settles a hair into or above the floor; a hop lifts it further than this.
const HOP_TOLERANCE: float = 0.002
## Sideways speed a 3 m/s roll may pick up over the joins, in m/s: about half a degree. The
## drift measured is 0.006 or 0.023, depending on how many bodies the tests before this one made.
const TURN_TOLERANCE: float = 0.03
const CUP_RADIUS: float = 0.054
const CUP_DEPTH: float = 0.1
## Shots round the cup floor, whose thin triangles are where a ball used to lose the ground.
const THIN_TRIANGLE_SHOTS: int = 24

var _hole: Fixture
var _ball: Ball
var _steps_taken: int = 0
var _rests_announced: int = 0
var _ground_losses_announced: int = 0
var _impact_speeds: Array[float] = []
var _impact_normals: Array[Vector3] = []
var _impact_landings: Array[bool] = []


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_hole = Fixture.new()
	auto_free(_hole)
	add_child(_hole)
	_ball = BALL_SCENE.instantiate()
	_ball.config = BallConfig.new()
	# The distances in these tests were set for this value; tuning the default must not move them.
	_ball.config.rolling_resistance = ROLLING_RESISTANCE
	_hole.add_child(_ball)
	_ball.wall_hit.connect(_on_ball_impact.bind(false))
	_ball.landed.connect(_on_ball_impact.bind(true))
	_ball.came_to_rest.connect(func() -> void: _rests_announced += 1)
	_ball.left_ground.connect(func() -> void: _ground_losses_announced += 1)
	_forget_impacts()


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


# Rolling and slowing down: BALL-02.


func test_a_soft_shot_stops_sooner_than_a_strong_one() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(10.0, 2.0))

	var soft: float = (await _shoot_until_rest(_on_floor(-4.0), Vector3.RIGHT * 0.5)).x + 4.0
	var strong: float = (await _shoot_until_rest(_on_floor(-4.0), Vector3.RIGHT * 2.0)).x + 4.0

	assert_float(soft).is_between(0.05, 0.5)
	assert_float(strong).is_between(1.5, 6.0)


func test_a_rolling_ball_only_slows_down_on_flat_ground_and_glides_to_a_stop() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(10.0, 2.0))
	_place_and_shoot(_on_floor(-4.0), Vector3.RIGHT * 2.0)

	var has_sped_up: bool = false
	var lost_while_rolling: float = 0.0
	var lost_while_gliding: float = 0.0
	var speed_before: float = _ball.linear_velocity.length()
	while await _step_while_moving():
		var speed: float = _ball.linear_velocity.length()
		has_sped_up = has_sped_up or speed > speed_before + TOLERANCE
		if speed > 1.0:
			lost_while_rolling = speed_before - speed
		elif speed > 0.0 and speed < _ball.config.glide_speed * 0.5:
			lost_while_gliding = maxf(lost_while_gliding, speed_before - speed)
		speed_before = speed

	assert_bool(has_sped_up).is_false()
	assert_float(lost_while_rolling).is_greater(0.0)
	assert_float(lost_while_gliding).is_between(TOLERANCE * 0.01, lost_while_rolling * 0.75)


func test_changed_settings_apply_to_a_ball_already_rolling() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(10.0, 2.0))
	var untouched: float = (await _shoot_until_rest(_on_floor(-4.0), Vector3.RIGHT * 2.0)).x
	_place_and_shoot(_on_floor(-4.0), Vector3.RIGHT * 2.0)
	await _step(10)

	_ball.config.set_value(&"rolling_resistance", _ball.config.rolling_resistance * 3.0)
	_ball.config.set_value(&"color", Color.RED)
	await _step_until_rest()

	assert_float(_ball.global_position.x).is_less(untouched - 0.5)
	var mesh: MeshInstance3D = _ball.get_node(^"%Mesh")
	assert_that(mesh.get_instance_shader_parameter(&"color")).is_equal(Color.RED)


func test_a_roll_across_the_joins_of_a_floor_never_turns_or_hops() -> void:
	_hole.add_triangle_floor(Vector3.ZERO, 6.0, 60)
	var direction: Vector3 = Vector3(1.0, 0.0, 0.13).normalized()
	_place_and_shoot(_on_floor(-2.8), direction * 3.0)

	var has_hopped: bool = false
	var has_turned: bool = false
	while await _step_while_moving():
		var height: float = _ball.global_position.y
		has_hopped = has_hopped or absf(height - _ball.config.radius) > HOP_TOLERANCE
		has_turned = has_turned or _ball.linear_velocity.cross(direction).length() > TURN_TOLERANCE

	assert_bool(has_hopped).is_false()
	assert_bool(has_turned).is_false()
	assert_array(_impact_speeds).is_empty()
	assert_float(_ball.global_position.x).is_greater(1.0)


func test_shots_in_every_direction_stay_on_a_floor_of_thin_triangles() -> void:
	_hole.add_cup_floor(Vector3.ZERO, 10.0, CUP_RADIUS, CUP_DEPTH)

	var shots_off_the_floor: int = 0
	for shot: int in THIN_TRIANGLE_SHOTS:
		var angle: float = TAU * shot / THIN_TRIANGLE_SHOTS + 0.003
		var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var along: Vector3 = Vector3(-sin(angle), 0.0, cos(angle))
		_place_and_shoot(outward * 0.6 + Vector3.UP * _ball.config.radius, along * 1.5)
		var has_left_the_floor: bool = false
		while not has_left_the_floor and await _step_while_moving():
			var height: float = _ball.global_position.y
			has_left_the_floor = absf(height - _ball.config.radius) > HOP_TOLERANCE
		shots_off_the_floor += int(has_left_the_floor)

	assert_int(shots_off_the_floor).is_equal(0)


## A rigid body carries a little of its past (the engine's contact cache), so two shots are
## not the same to the last digit: they end within a millimetre.
func test_the_same_shot_ends_in_the_same_place_every_time() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 4.0))
	_hole.add_wall(Vector3(1.0, 0.1, 0.0), Vector3(0.1, 0.2, 2.0), 45.0)
	_hole.add_wall(Vector3(1.0, 0.1, 1.5), Vector3(4.0, 0.2, 0.1))
	var shot: Vector3 = Vector3(2.5, 0.0, 0.2)

	var first: Vector3 = await _shoot_until_rest(_on_floor(0.0), shot)
	var second: Vector3 = await _shoot_until_rest(_on_floor(0.0), shot)

	assert_vector(second).is_equal_approx(first, Vector3.ONE * TOLERANCE)
	assert_float(first.distance_to(_on_floor(0.0))).is_greater(0.5)


# Fully stopped: BALL-10.


func test_a_ball_is_at_rest_and_says_so_only_after_staying_still_for_the_rest_time() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 2.0))
	_place_and_shoot(_on_floor(0.0), Vector3.RIGHT * 0.5)
	while _ball.linear_velocity.length() > 0.005:
		await _step(1)

	var was_at_rest_when_it_stopped: bool = _ball.is_at_rest
	var time_until_rest: float = await _step_until_rest() / 60.0

	assert_bool(was_at_rest_when_it_stopped).is_false()
	assert_float(time_until_rest).is_between(0.01, _ball.config.rest_time)
	assert_int(_rests_announced).is_equal(1)


func test_a_ball_too_slow_for_a_ramp_rolls_back_and_never_rests_at_the_top() -> void:
	_add_ramp_up_to_a_ledge()
	_place_and_shoot(_on_floor(-0.1), Vector3.RIGHT * 1.0)

	var has_paused_on_the_ramp: bool = false
	var has_rested_on_the_ramp: bool = false
	while await _step_while_moving():
		var is_on_the_ramp: bool = _ball.global_position.y > _ball.config.radius + 0.01
		var is_slow: bool = _ball.linear_velocity.length() < 0.1
		has_paused_on_the_ramp = has_paused_on_the_ramp or (is_on_the_ramp and is_slow)
		has_rested_on_the_ramp = has_rested_on_the_ramp or (is_on_the_ramp and _ball.is_at_rest)

	assert_bool(has_paused_on_the_ramp).is_true()
	assert_bool(has_rested_on_the_ramp).is_false()
	assert_float(_ball.global_position.x).is_less(0.0)


## Put down, not shot: on a gentle ramp the ball stays, even when the engine wakes it; on a
## steep one it rolls down on its own, as a moving ball, and rests once against the wall at its
## foot.
func test_a_ball_put_on_a_ramp_stays_if_it_is_gentle_and_rolls_down_if_it_is_steep() -> void:
	_hole.add_ramp(Vector3(0.0, 0.0, 3.0), 1.0, 0.03, 1.0)
	_hole.add_ramp(Vector3.ZERO, 0.5, 0.15, 2.0)
	_hole.add_wall(Vector3(-0.05, 0.1, 0.0), Vector3(0.1, 0.4, 2.0))
	_ball.place_at(Vector3(0.5, 0.015 + _ball.config.radius / cos(atan(0.03)), 3.0))
	await _step(60)  # it may settle a hair onto the ramp first
	var on_the_gentle_ramp: Vector3 = _ball.global_position
	var rests_before: int = _rests_announced
	_ball.sleeping = false
	await _step(60)
	var has_stayed: bool = _ball.is_at_rest and _rests_announced == rests_before
	var moved_on_the_gentle_ramp: float = _ball.global_position.distance_to(on_the_gentle_ramp)

	_rests_announced = 0
	_ball.place_at(Vector3(0.3, 0.09 + _ball.config.radius / cos(atan(0.3)), 0.0))
	await _step(10)
	var has_moved_on_its_own: bool = not _ball.is_at_rest
	await _step_until_rest()

	assert_bool(has_stayed).is_true()
	assert_float(moved_on_the_gentle_ramp).is_less(0.002)
	assert_bool(has_moved_on_its_own).is_true()
	assert_float(_ball.global_position.x).is_between(0.0, 0.1)
	assert_int(_rests_announced).is_equal(1)


func test_a_shot_into_the_wall_the_ball_leans_on_is_a_wall_hit() -> void:
	_hole.add_ramp(Vector3.ZERO, 0.5, 0.15, 2.0)
	_hole.add_wall(Vector3(-0.05, 0.1, 0.0), Vector3(0.1, 0.4, 2.0))
	await _shoot_until_rest(Vector3(0.3, 0.09 + _ball.config.radius, 0.0), Vector3.LEFT * 1.0)
	_forget_impacts()

	_ball.shoot(Vector3.LEFT * 2.0)
	await _step(5)

	assert_int(_impact_speeds.size()).is_equal(1)
	assert_float(_impact_speeds[0]).is_greater(1.5)


func test_a_ball_in_a_dip_between_two_ramps_comes_to_rest() -> void:
	_hole.add_ramp(Vector3.ZERO, 0.5, 0.15, 2.0)
	_hole.add_ramp(Vector3.ZERO, -0.5, 0.15, 2.0)
	_place_and_shoot(Vector3(0.3, 0.09 + _ball.config.radius, 0.0), Vector3.LEFT * 0.5)

	await _step_until_rest()

	assert_bool(_ball.is_at_rest).is_true()
	assert_float(absf(_ball.global_position.x)).is_less(0.05)


# Shooting and placing: SHOT-03, FLOW-01.


func test_shoot_is_ignored_while_the_ball_moves() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 2.0))
	_place_and_shoot(_on_floor(0.0), Vector3.RIGHT * 1.0)
	await _step(5)

	_ball.shoot(Vector3.BACK * 3.0)
	await _step(5)

	assert_float(absf(_ball.linear_velocity.z)).is_less(TOLERANCE)


func test_place_at_puts_a_moving_ball_at_rest_at_the_point() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 2.0))
	_place_and_shoot(_on_floor(0.0), Vector3.RIGHT * 1.0)
	await _step(5)

	_ball.place_at(_on_floor(-1.0))
	await _step(30)

	assert_bool(_ball.is_at_rest).is_true()
	assert_vector(_ball.global_position).is_equal_approx(_on_floor(-1.0), Vector3.ONE * TOLERANCE)


# Bouncing off walls: BALL-03.


## A ball that rolls into a wall leaves it rolling the new way: its old spin would eat most of
## its rebound within a quarter of a second.
func test_a_ball_bounces_back_off_a_wall_and_keeps_most_of_its_rebound() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 2.0))
	_hole.add_wall(Vector3(1.0, 0.1, 0.0), Vector3(0.1, 0.2, 2.0))
	_place_and_shoot(_on_floor(0.5), Vector3.RIGHT * 2.0)

	var speed_before: float = await _step_until_impact()
	var rebound: float = -_ball.linear_velocity.x
	await _step(15)

	assert_float(speed_before).is_between(1.0, 2.0)
	assert_int(_impact_speeds.size()).is_equal(1)
	assert_float(_impact_speeds[0]).is_equal_approx(speed_before, 0.1)
	assert_bool(_impact_landings[0]).is_false()
	assert_vector(_impact_normals[0]).is_equal_approx(Vector3.LEFT, Vector3.ONE * 0.01)
	assert_float(rebound).is_between(0.3, speed_before - TOLERANCE)
	assert_float(-_ball.linear_velocity.x).is_greater(0.9)


# Sparks on wall hits: BALL-07.


func test_a_wall_hit_throws_sparks_only_from_the_minimum_speed() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(4.0, 2.0))
	_hole.add_wall(Vector3(1.0, 0.1, 0.0), Vector3(0.1, 0.2, 2.0))
	var sparks: BallBounceParticlesFeedbackChannel = _ball.get_node(^"Feedback/WallHit/Particles")
	var minimum: float = sparks.speeds.min_speed

	_place_and_shoot(_on_floor(0.8), Vector3.RIGHT * minimum * 0.6)
	var soft: float = await _step_until_impact()
	var after_soft: bool = sparks.is_showing()
	await _step(STEPS_PER_SECOND)
	_forget_impacts()
	_place_and_shoot(_on_floor(0.5), Vector3.RIGHT * minimum * 2.0)
	var hard: float = await _step_until_impact()

	assert_float(soft).is_less(minimum)
	assert_bool(after_soft).is_false()
	assert_float(hard).is_greater(minimum)
	assert_bool(sparks.is_showing()).is_true()


# Ramps, jumps and landing: BALL-04.


func test_a_fast_ball_climbs_a_ramp() -> void:
	_add_ramp_up_to_a_ledge()

	var resting: Vector3 = await _shoot_until_rest(_on_floor(-0.5), Vector3.RIGHT * 2.5)

	assert_float(resting.x).is_greater(0.6)
	assert_float(resting.y).is_equal_approx(0.15 + _ball.config.radius, HOP_TOLERANCE)


func test_a_ball_off_an_edge_says_so_flies_lands_bounces_a_little_and_rolls_on() -> void:
	_hole.add_floor(Vector3(-1.0, 0.3, 0.0), Vector2(2.0, 2.0))
	_hole.add_floor(Vector3(2.0, 0.0, 0.0), Vector2(4.0, 2.0))
	_place_and_shoot(_on_floor(-0.5, 0.3), Vector3.RIGHT * 1.5)

	await _step_until_impact()
	var landing: Vector3 = _ball.global_position
	var has_flown_before_landing: bool = landing.x > 0.2 and _impact_landings[0]
	var bounce_height: float = 0.0
	while await _step_while_moving():
		bounce_height = maxf(bounce_height, _ball.global_position.y - landing.y)

	assert_bool(has_flown_before_landing).is_true()
	assert_int(_ground_losses_announced).is_between(1, 4)  # the edge, then each small bounce
	assert_float(_impact_speeds[0]).is_greater(2.0)
	assert_float(bounce_height).is_between(0.005, 0.1)
	assert_float(_ball.global_position.x).is_greater(landing.x + 0.3)
	assert_float(_ball.global_position.y).is_equal_approx(_ball.config.radius, HOP_TOLERANCE)


# Dropping into the cup: BALL-05.


func test_a_slow_ball_drops_into_the_cup_and_a_fast_one_rolls_over() -> void:
	_hole.add_cup_floor(Vector3.ZERO, 10.0, CUP_RADIUS, CUP_DEPTH)

	var slow: Vector3 = await _shoot_until_rest(_on_floor(-0.5), Vector3.RIGHT * 1.2)
	var fast: Vector3 = await _shoot_until_rest(_on_floor(-0.5), Vector3.RIGHT * 3.0)

	assert_float(slow.y).is_less(-CUP_DEPTH * 0.5)
	assert_float(Vector2(slow.x, slow.z).length()).is_less(CUP_RADIUS)
	assert_float(fast.x).is_greater(CUP_RADIUS + 0.1)
	assert_float(fast.y).is_equal_approx(_ball.config.radius, HOP_TOLERANCE)


# What the tests share.


## A ramp from x = 0 up to a ledge 0.15 m high at x = 0.5, with flat floor before and after.
func _add_ramp_up_to_a_ledge() -> void:
	_hole.add_floor(Vector3(-1.0, 0.0, 0.0), Vector2(2.0, 2.0))
	_hole.add_ramp(Vector3.ZERO, 0.5, 0.15, 2.0)
	_hole.add_floor(Vector3(1.5, 0.15, 0.0), Vector2(2.0, 2.0))


## Where the ball's centre is when it sits on a floor of `floor_height` at `x`.
func _on_floor(x: float, floor_height: float = 0.0) -> Vector3:
	return Vector3(x, floor_height + _ball.config.radius, 0.0)


func _place_and_shoot(from: Vector3, velocity: Vector3) -> void:
	_ball.place_at(from)
	_forget_impacts()
	_steps_taken = 0
	_rests_announced = 0
	_ground_losses_announced = 0
	_ball.shoot(velocity)


func _step(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## Steps once and says whether the shot is still running. A ball that never comes to rest
## fails the test instead of hanging it.
func _step_while_moving() -> bool:
	if _ball.is_at_rest:
		return false
	_steps_taken += 1
	if _steps_taken > MAX_STEPS:
		fail("The ball did not come to rest within %d steps." % MAX_STEPS)
		return false
	await get_tree().physics_frame
	return true


## Steps until the ball is at rest and returns how many steps it took.
func _step_until_rest() -> int:
	var steps: int = 0
	while await _step_while_moving():
		steps += 1
	return steps


## Steps until the ball hits something and returns how fast it was going just before, or 0 if
## it never hits anything.
func _step_until_impact() -> float:
	for i: int in MAX_STEPS:
		var speed_before: float = _ball.linear_velocity.length()
		await get_tree().physics_frame
		if not _impact_speeds.is_empty():
			return speed_before
	return 0.0


## Shoots from `from` and returns where the ball comes to rest.
func _shoot_until_rest(from: Vector3, velocity: Vector3) -> Vector3:
	_place_and_shoot(from, velocity)
	await _step_until_rest()
	return _ball.global_position


func _forget_impacts() -> void:
	_impact_speeds.clear()
	_impact_normals.clear()
	_impact_landings.clear()


func _on_ball_impact(collision: Collision3D, is_landing: bool) -> void:
	_impact_speeds.append(collision.speed)
	_impact_normals.append(collision.normal)
	_impact_landings.append(is_landing)
