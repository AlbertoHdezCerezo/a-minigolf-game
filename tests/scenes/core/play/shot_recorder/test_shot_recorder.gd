extends GdUnitTestSuite
## ShotRecorder: shots fired without a screen on small pieces of a hole. It writes down the way of
## the ball, its bumps and its flights; a corner is one bump, a tiny hop no flight and the cup's
## side no wall; the same shot gives the same recording; a ball that is picked up, or that was not
## shot, leaves none; a held one is waited for; a shot cut short is sent as far as it got. RULE-08,
## RULE-09, ARC-39.

const Fixture := preload("res://tests/scenes/core/world/ball/test_ball_fixture.gd")
const BALL_SCENE: PackedScene = preload("res://scenes/core/world/ball/ball.tscn")
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1200
const WITHIN: Vector3 = Vector3.ONE * 0.001
const STEP: float = 1.0 / STEPS_PER_SECOND

var _hole: Fixture
var _ball: Ball
var _recorder: ShotRecorder
var _recordings: Array[ShotRecording] = []


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_recordings = []
	_hole = auto_free(Fixture.new())
	add_child(_hole)
	_ball = BALL_SCENE.instantiate()
	_ball.config = BallConfig.new()
	_hole.add_child(_ball)
	_recorder = ShotRecorder.new()
	_recorder.ball = _ball
	_hole.add_child(_recorder)
	_recorder.shot_recorded.connect(
		func(recording: ShotRecording) -> void: _recordings.append(recording)
	)


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_a_plain_roll_is_its_way_from_the_shot_to_the_rest() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(6.0, 2.0))
	var from: Vector3 = _put(Vector3(-2.0, 0.0, 0.0))

	await _shoot(Vector3.RIGHT * 0.8)

	assert_int(_recordings.size()).is_equal(1)
	var recording: ShotRecording = _recordings[0]
	assert_vector(recording.points[0]).is_equal_approx(from, WITHIN)
	assert_vector(recording.points[-1]).is_equal_approx(_ball.global_position, WITHIN)
	assert_int(recording.times.size()).is_equal(recording.points.size())
	assert_float(recording.times[0]).is_zero()
	assert_array(recording.bumps).is_empty()
	assert_array(recording.flights).is_empty()


func test_a_wall_is_one_bump_where_the_ball_hit_it(
	from: float,
	# gdUnit4 finds the parameters by this name.
	# gdlint:ignore = unused-argument
	test_parameters: Array = [[-0.5], [-0.48], [-0.46], [-0.44], [-0.42], [-0.4]]
) -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(6.0, 2.0))
	_hole.add_wall(Vector3(0.5, 0.05, 0.0), Vector3(0.1, 0.1, 2.0))
	_put(Vector3(from, 0.0, 0.0))

	await _shoot(Vector3.RIGHT * 1.2)

	var recording: ShotRecording = _recordings[0]
	assert_int(recording.bumps.size()).is_equal(1)
	var bump: ShotBump = recording.bumps[0]
	assert_vector(bump.normal).is_equal_approx(Vector3.LEFT, WITHIN)
	assert_float(bump.place.x).is_equal_approx(0.45 - _ball.config.radius, 0.02)
	assert_bool(recording.points.has(bump.place)).is_true()
	for index: int in range(1, recording.times.size()):
		assert_float(recording.times[index]).is_greater(recording.times[index - 1])


func test_a_corner_is_one_bump() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(6.0, 6.0))
	_hole.add_wall(Vector3(0.5, 0.05, 0.0), Vector3(0.1, 0.1, 2.0))
	_hole.add_wall(Vector3(0.0, 0.05, 0.5), Vector3(2.0, 0.1, 0.1))
	# A little off the middle, so it meets one wall just after the other.
	_put(Vector3(0.0, 0.0, 0.01))

	await _shoot(Vector3(1.0, 0.0, 1.0))

	assert_int(_recordings[0].bumps.size()).is_equal(1)


func test_the_side_of_the_cup_is_no_wall() -> void:
	var cup: Cup = preload("res://scenes/core/world/cup/cup.tscn").instantiate()
	_hole.add_child(cup)
	_hole.add_cup_floor(Vector3.ZERO, 2.0, cup.radius, cup.depth)
	_recorder.cup = cup
	var hits: Array[Collision3D] = []
	_ball.wall_hit.connect(func(collision: Collision3D) -> void: hits.append(collision))
	_put(Vector3(-0.3, 0.0, 0.0))

	await _shoot(Vector3.RIGHT * 0.8)

	assert_array(hits).is_not_empty()
	assert_array(_recordings[0].bumps).is_empty()


func test_a_fall_off_a_ledge_is_a_flight_that_ends_where_it_landed() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(2.0, 2.0))
	_hole.add_floor(Vector3(3.0, -0.3, 0.0), Vector2(8.0, 2.0))
	_put(Vector3(0.5, 0.0, 0.0))

	await _shoot(Vector3.RIGHT * 1.5)

	var recording: ShotRecording = _recordings[0]
	assert_int(recording.flights.size()).is_equal(1)
	var flight: ShotFlight = recording.flights[0]
	# Thirty centimetres down take about a quarter of a second.
	assert_float(flight.duration).is_equal_approx(0.25, 0.05)
	assert_float(flight.landing.y).is_equal_approx(-0.3 + _ball.config.radius, 0.03)
	assert_float(flight.landing.x).is_greater(1.0)


func test_a_hop_is_no_flight() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(2.0, 2.0))
	_hole.add_floor(Vector3(3.0, -0.05, 0.0), Vector2(8.0, 2.0))
	_put(Vector3(0.5, 0.0, 0.0))

	await _shoot(Vector3.RIGHT * 1.5)

	assert_array(_recordings[0].flights).is_empty()


func test_the_same_shot_gives_the_same_bumps() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(6.0, 2.0))
	_hole.add_wall(Vector3(0.5, 0.05, 0.0), Vector3(0.1, 0.1, 2.0))
	for i: int in 2:
		_put(Vector3(-0.5, 0.0, 0.0))
		await _shoot(Vector3(1.5, 0.0, 0.3))

	var first: ShotRecording = _recordings[0]
	var second: ShotRecording = _recordings[1]
	assert_int(second.bumps.size()).is_equal(first.bumps.size())
	assert_float(second.bumps[0].seconds).is_equal_approx(first.bumps[0].seconds, STEP * 1.5)
	assert_vector(second.bumps[0].place).is_equal_approx(first.bumps[0].place, Vector3.ONE * 0.01)


func test_a_ball_picked_up_on_its_way_leaves_no_recording() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(6.0, 2.0))
	_put(Vector3(-2.0, 0.0, 0.0))
	_ball.shoot(Vector3.RIGHT)
	await _step(10)

	_put(Vector3.ZERO)
	await _step(10)
	_recorder.cut_short()

	assert_array(_recordings).is_empty()


func test_a_held_ball_is_waited_for() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(6.0, 2.0))
	_put(Vector3(-2.0, 0.0, 0.0))
	await _shoot(Vector3.RIGHT * 0.8)
	var usual: float = _recordings[0].times[-1]

	_put(Vector3(-2.0, 0.0, 0.0))
	_ball.shoot(Vector3.RIGHT * 0.8)
	await _step(10)
	_ball.is_held = true
	await _step(STEPS_PER_SECOND * 2)
	_ball.is_held = false
	await _step_until_rest()

	assert_float(_recordings[1].times[-1]).is_equal_approx(usual, 0.2)


func test_cleared_it_drops_the_shot_under_way() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(6.0, 2.0))
	_put(Vector3(-2.0, 0.0, 0.0))
	_ball.shoot(Vector3.RIGHT * 0.5)
	await _step(10)

	_recorder.clear()
	_recorder.cut_short()
	await _step_until_rest()

	assert_array(_recordings).is_empty()


func test_a_shot_cut_short_is_sent_as_far_as_it_got() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(6.0, 2.0))
	_put(Vector3(-2.0, 0.0, 0.0))
	_ball.shoot(Vector3.RIGHT * 0.8)
	await _step(10)

	_recorder.cut_short()
	var reached: Vector3 = _ball.global_position
	await _step_until_rest()

	assert_int(_recordings.size()).is_equal(1)
	assert_vector(_recordings[0].points[-1]).is_equal_approx(reached, WITHIN)
	assert_float(_recordings[0].times[-1]).is_equal_approx(10 * STEP, STEP * 1.5)


func test_cut_short_at_rest_it_sends_nothing_more() -> void:
	_hole.add_floor(Vector3.ZERO, Vector2(6.0, 2.0))
	_put(Vector3(-2.0, 0.0, 0.0))
	await _shoot(Vector3.RIGHT * 0.5)

	_recorder.cut_short()

	assert_int(_recordings.size()).is_equal(1)


## Puts the ball down on [param ground], and returns where it lies.
func _put(ground: Vector3) -> Vector3:
	var place: Vector3 = ground + Vector3.UP * _ball.config.radius
	_ball.place_at(place)
	return place


func _shoot(velocity: Vector3) -> void:
	_ball.shoot(velocity)
	await _step_until_rest()


func _step(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _step_until_rest() -> void:
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)
