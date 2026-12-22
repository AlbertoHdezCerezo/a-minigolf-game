extends GdUnitTestSuite
## LevelGameLoop: shots fired without a screen at the real main scene, on the Tower Stair. The
## game opens ready on the tee; a slow shot into the cup is holed once, with the cup's thud; a
## fast one rides over the cup and one that lips out plays on, touching nothing of the cup's
## own; a ball off the kicker's side is lost once and is back on the tee. A ball
## that stops on the course shows its ready pulse; one that is holed, lost or put back on the
## tee shows none. LVL-01, FLOW-01, FLOW-02, FLOW-04, BALL-05, BALL-06, BALL-09, ARC-14.

const Fairway := preload("res://tests/scenes/core/course/test_prototype_level_fixture.gd")
const CUP_THUD: ContactSound = preload("res://resources/core/sound/sounds/cup_thud.tres")
const MAIN_SCENE: PackedScene = preload("res://scenes/core/level_game_loop/level_game_loop.tscn")
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s (#21).
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
## Long enough for any shot of these tests to finish.
const MAX_STEPS: int = 1200
const TOLERANCE: float = 0.0001
## How far from the cup the shots at it start, on the island green's open side.
const RUN_UP: float = 0.1
const SLOW: float = 0.6
const FAST: float = 3.0
## A shot that dips into the cup off its centre and lips out.
const LIP_OUT: float = 1.0
const LIP_OUT_OFF_CENTRE: float = 0.015
## How far before the kicker's lip the shot off its side starts.
const BEFORE_THE_LIP: float = 0.03

var _loop: LevelGameLoop
var _level: Level
var _ball: Ball
var _cup: Cup
var _changes: Array[LevelGameState.Status] = []
var _entries: Array[Ball] = []
var _falls: Array[bool] = []
## Every body the ball hit or landed on.
var _touched: Array[Object] = []


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_loop = MAIN_SCENE.instantiate()
	add_child(_loop)
	auto_free(_loop)
	_level = _loop.get_node("%Level")
	_ball = _level.ball
	_cup = _level.course.cup
	_changes = []
	_entries = []
	_falls = []
	_touched = []
	_ball.landed.connect(func(hit: Collision3D) -> void: _touched.append(hit.collider))
	_ball.wall_hit.connect(func(hit: Collision3D) -> void: _touched.append(hit.collider))
	_loop.status_changed.connect(
		func(status: LevelGameState.Status) -> void: _changes.append(status)
	)
	_cup.ball_entered.connect(func(ball: Ball) -> void: _entries.append(ball))
	_level.ball_fell_out.connect(func() -> void: _falls.append(true))
	# Shapes added to the tree answer queries after a physics frame (#21).
	await get_tree().physics_frame


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_game_opens_ready_with_the_ball_at_rest_on_the_tee() -> void:
	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.READY)
	assert_vector(_ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_bool(_ball.is_at_rest).is_true()


func test_a_slow_shot_into_the_cup_is_holed_once_with_the_cups_thud() -> void:
	_ball.place_at(_beside_the_cup())

	_ball.shoot(Vector3.LEFT * SLOW)
	await _step_until_rest()

	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.HOLED)
	assert_array(_changes).is_equal([LevelGameState.Status.ROLLING, LevelGameState.Status.HOLED])
	assert_array(_entries).is_equal([_ball])
	assert_object((_ball.get_node("%Thud") as ContactSoundPlayer).sound).is_same(CUP_THUD)
	assert_bool(_ready_pulse().is_playing()).is_false()
	assert_bool(_cup.holds(_ball.global_position)).is_true()


func test_a_holed_ball_stays_in_the_cup() -> void:
	_ball.place_at(_beside_the_cup())
	_ball.shoot(Vector3.LEFT * SLOW)
	await _step_until_rest()

	await _step(STEPS_PER_SECOND)

	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.HOLED)
	assert_bool(_cup.holds(_ball.global_position)).is_true()


func test_a_fast_shot_rides_over_the_cup_and_play_goes_on() -> void:
	_ball.place_at(_beside_the_cup())

	_ball.shoot(Vector3.LEFT * FAST)
	await _step_until_past_the_cup()

	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.ROLLING)
	assert_array(_changes).is_equal([LevelGameState.Status.ROLLING])
	assert_array(_entries).is_empty()
	assert_array(_touched).not_contains([_cup.get_node("%Liner")])


func test_a_shot_that_lips_out_never_touches_the_cups_liner() -> void:
	_ball.place_at(_beside_the_cup() + Vector3.BACK * LIP_OUT_OFF_CENTRE)

	_ball.shoot(Vector3.LEFT * LIP_OUT)
	await _step_until_rest()

	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.READY)
	assert_array(_entries).is_empty()
	assert_array(_touched).not_contains([_cup.get_node("%Liner")])


func test_a_shot_that_stops_on_the_course_is_ready_again() -> void:
	_ball.shoot(Vector3.LEFT * SLOW)
	await _step_until_rest()

	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.READY)
	assert_array(_changes).is_equal([LevelGameState.Status.ROLLING, LevelGameState.Status.READY])
	assert_array(_falls).is_empty()


func test_the_game_opens_without_a_ready_pulse() -> void:
	assert_bool(_ready_pulse().is_playing()).is_false()


func test_a_shot_that_stops_on_the_course_shows_the_ready_pulse() -> void:
	_ball.shoot(Vector3.LEFT * SLOW)
	await _step_until_rest()

	assert_bool(_ready_pulse().is_playing()).is_true()


func test_the_ready_pulse_ends_with_the_next_shot() -> void:
	_ball.shoot(Vector3.LEFT * SLOW)
	await _step_until_rest()

	_ball.shoot(Vector3.LEFT * SLOW)

	assert_bool(_ready_pulse().is_playing()).is_false()


func test_a_ball_off_the_kickers_side_is_lost_once_and_back_on_the_tee() -> void:
	_ball.place_at(_on_the_kicker())

	_ball.shoot(Fairway.side(_near_the_lip()) * 1.0)
	await _step_until_rest()

	assert_array(_changes).is_equal(
		[LevelGameState.Status.ROLLING, LevelGameState.Status.LOST, LevelGameState.Status.READY]
	)
	assert_int(_falls.size()).is_equal(1)
	assert_bool(_ready_pulse().is_playing()).is_false()
	assert_vector(_ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_bool(_ball.is_at_rest).is_true()


func test_a_reset_mid_roll_puts_the_ball_on_the_tee_ready() -> void:
	_ball.shoot(Vector3.LEFT * FAST)
	await _step(5)

	_loop.reset()

	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.READY)
	assert_bool(_ready_pulse().is_playing()).is_false()
	assert_vector(_ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_bool(_ball.is_at_rest).is_true()


func _ready_pulse() -> BallReadyPulse:
	return _ball.get_node("%ReadyPulse")


func _on_the_tee() -> Vector3:
	return _level.course.tee.ball_position(_ball.config.radius)


## On the green, on the cup's open side: a shot to the left from here crosses the cup.
func _beside_the_cup() -> Vector3:
	return _cup.global_position + Vector3(RUN_UP, _ball.config.radius, 0.0)


## How far along the fairway the shot off the kicker's side starts.
func _near_the_lip() -> float:
	return Fairway.length() - BEFORE_THE_LIP


## Where the ball's centre is when it stands on the kicker's centreline, near its lip.
func _on_the_kicker() -> Vector3:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var above: Vector3 = Fairway.point(_near_the_lip()) + Vector3.UP * 2.0
	var floor_point: Vector3 = Fairway.surface_below(space, above).position
	return floor_point + Vector3.UP * _ball.config.radius


func _step(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## Steps until the ball is at rest. A ball that never comes to rest fails the test.
func _step_until_rest() -> void:
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)


## Steps until the ball has crossed the cup, from its open side to past its far rim.
func _step_until_past_the_cup() -> void:
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _ball.global_position.x < _cup.global_position.x - _cup.radius - _ball.config.radius:
			return
	fail("The ball did not cross the cup within %d steps." % MAX_STEPS)


func _within() -> Vector3:
	return Vector3.ONE * TOLERANCE
