extends GdUnitTestSuite
## LevelGameLoop played under a mode: real shots on a short lane, with limits. Holing out with
## the last shot allowed completes the level; a last shot that stops outside the cup fails it,
## and so does the time running out while the ball rolls. A lost ball and a reset start the
## limits again. The loop ends with the shots, the time and the outcome. Started again it keeps
## its mode, and a hole given without one has no limits. RULE-01, RULE-04, RULE-05, RULE-06,
## FLOW-02, ARC-26.

const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/play/level_game_loop/level_game_loop.tscn"
)
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s (#21).
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
## Long enough for any shot of these tests to finish.
const MAX_STEPS: int = 1200
## Enough to roll two tiles into the cup, and no more.
const INTO_THE_CUP: float = 0.84
## Stops on the lane, before the cup.
const SHORT: float = 0.3
## A time that runs out while the ball rolls to the cup.
const SHORT_TIME: float = 0.2

var _loop: LevelGameLoop
var _ball: Ball
var _lane: HoleData
var _outcomes: Array[StringName] = []
var _results: Array[LevelResult] = []


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_loop = LEVEL_GAME_LOOP.instantiate()
	add_child(_loop)
	auto_free(_loop)
	# The focus, as the GameLoop gives it to the loop being played: without it the time waits.
	_loop.controller.enabled = true
	_ball = (_loop.get_node("%Hole") as Hole).ball
	_lane = HoleData.new()
	_lane.set_tile(0, Vector2i(0, 0), HoleTile.new(&"tee"))
	_lane.set_tile(0, Vector2i(1, 0), HoleTile.new(&"floor"))
	_lane.set_tile(0, Vector2i(2, 0), HoleTile.new(&"cup", 0, GridSide.EAST))
	_outcomes = []
	_results = []
	_loop.ended.connect(_on_loop_ended)


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_holing_out_with_the_last_shot_allowed_completes_the_level() -> void:
	await _play_under([ShotLimit.new(1)])

	await _shoot(Vector3.RIGHT * INTO_THE_CUP)
	await _wait_for_the_end()

	assert_array(_outcomes).is_equal([LevelGameLoop.COMPLETED])
	assert_int(_results[0].shots).is_equal(1)
	assert_float(_results[0].seconds).is_greater(0.0)
	assert_bool(_results[0].is_completed).is_true()


func test_the_last_shot_stopping_outside_the_cup_fails_the_level() -> void:
	await _play_under([ShotLimit.new(2)])

	await _shoot(Vector3.RIGHT * SHORT)
	assert_array(_outcomes).is_empty()
	await _shoot(Vector3.RIGHT * SHORT)

	assert_array(_outcomes).is_equal([LevelGameLoop.FAILED])
	assert_int(_results[0].shots).is_equal(2)
	assert_bool(_results[0].is_completed).is_false()


func test_the_time_running_out_fails_the_level_while_the_ball_rolls() -> void:
	await _play_under([TimeLimit.new(SHORT_TIME)])

	_ball.shoot(Vector3.RIGHT * INTO_THE_CUP)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if not _outcomes.is_empty():
			break

	assert_array(_outcomes).is_equal([LevelGameLoop.FAILED])
	assert_float(_results[0].seconds).is_equal_approx(SHORT_TIME, 2.0 / STEPS_PER_SECOND)
	assert_bool(_ball.is_at_rest).is_false()


func test_a_level_failed_by_time_stays_over_once_its_ball_rests() -> void:
	await _play_under([TimeLimit.new(SHORT_TIME)])

	await _shoot(Vector3.RIGHT * SHORT)

	assert_array(_outcomes).is_equal([LevelGameLoop.FAILED])
	assert_bool(_shot_controller().enabled).is_false()


func test_a_ball_lost_after_the_level_failed_does_not_start_it_again() -> void:
	await _play_under([TimeLimit.new(SHORT_TIME)])
	_ball.shoot(Vector3.LEFT * INTO_THE_CUP)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _loop.get_status() == LevelGameState.Status.LOST:
			break

	assert_array(_outcomes).is_equal([LevelGameLoop.FAILED])
	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.LOST)
	assert_bool(_shot_controller().enabled).is_false()


func test_a_last_shot_that_is_lost_starts_the_level_again() -> void:
	await _play_under([ShotLimit.new(1)])

	await _shoot(Vector3.LEFT * INTO_THE_CUP)
	assert_array(_outcomes).is_empty()
	await _shoot(Vector3.RIGHT * INTO_THE_CUP)
	await _wait_for_the_end()

	assert_array(_outcomes).is_equal([LevelGameLoop.COMPLETED])


func test_a_reset_starts_the_limits_again() -> void:
	await _play_under([ShotLimit.new(2)])

	await _shoot(Vector3.RIGHT * SHORT)
	_loop.reset()
	await _shoot(Vector3.RIGHT * SHORT)

	assert_array(_outcomes).is_empty()


func test_a_failed_level_cannot_be_shot_and_shows_no_ready_pulse() -> void:
	await _play_under([ShotLimit.new(1)])

	await _shoot(Vector3.RIGHT * SHORT)

	var pulse: BallReadyPulseFeedbackChannel = _ball.get_node("Feedback/Ready/ReadyPulse")
	assert_bool(_shot_controller().enabled).is_false()
	assert_bool(pulse.is_playing()).is_false()


func test_a_failed_level_started_again_can_be_shot_under_the_same_limits() -> void:
	await _play_under([ShotLimit.new(1)])
	await _shoot(Vector3.RIGHT * SHORT)

	_loop.start()

	assert_bool(_shot_controller().enabled).is_true()
	await _shoot(Vector3.RIGHT * SHORT)
	assert_array(_outcomes).is_equal([LevelGameLoop.FAILED, LevelGameLoop.FAILED])


func test_a_hole_given_without_a_mode_has_no_limits() -> void:
	await _play_under([ShotLimit.new(1)])

	_loop.start({LevelGameLoop.HOLE: _lane})
	await get_tree().physics_frame
	await _shoot(Vector3.RIGHT * SHORT)

	assert_array(_outcomes).is_empty()
	assert_bool(_loop.is_running).is_true()


func _play_under(constraints: Array[GameConstraint]) -> void:
	var mode := LevelGameMode.new()
	mode.constraints = constraints
	_loop.start({LevelGameLoop.HOLE: _lane, LevelGameLoop.MODE: mode})
	# Shapes added to the tree answer queries after a physics frame (#21).
	await get_tree().physics_frame


## Shoots, and waits until the ball rests and the loop has had a step to act on it.
func _shoot(velocity: Vector3) -> void:
	_ball.shoot(velocity)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _ball.is_at_rest:
			await get_tree().physics_frame
			await get_tree().physics_frame
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)


## Past the pause for the cup's drop sound.
func _wait_for_the_end() -> void:
	await get_tree().create_timer(_loop.hole_out_delay * 2.0).timeout


func _shot_controller() -> ShotController:
	return _loop.get_node("%Hole").get_node("%ShotController")


func _on_loop_ended(outcome: StringName, data: Dictionary) -> void:
	_outcomes.append(outcome)
	_results.append(data[LevelGameLoop.RESULT])
