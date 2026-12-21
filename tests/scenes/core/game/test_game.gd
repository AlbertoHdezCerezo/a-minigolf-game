extends GdUnitTestSuite
## Game: the real main scene, played without a screen. It opens straight into the hole, with
## the ball at rest on the tee; where the game cannot close itself, holing out starts the same
## hole again; where it can, holing out finishes the game. The window closing is not
## tested: it would end the test run. FLOW-01, FLOW-02, ARC-17.

const MAIN_SCENE: PackedScene = preload("res://scenes/core/game/game.tscn")
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s (#21).
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
## Long enough for the shot of these tests to finish.
const MAX_STEPS: int = 1200
const TOLERANCE: float = 0.0001
## How far from the cup the shot at it starts, on the island green's open side.
const RUN_UP: float = 0.1
const SLOW: float = 0.6
## How long the tests wait for the hole to end, in real milliseconds.
const END_TIMEOUT: int = 2000

var _game: Game
var _finishes: Array[bool] = []


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_game = auto_free(MAIN_SCENE.instantiate())
	_finishes = []
	_game.finished.connect(func() -> void: _finishes.append(true))


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_game_opens_in_the_hole_with_the_ball_at_rest_on_the_tee() -> void:
	add_child(_game)

	var loop: LevelGameLoop = _game.get_active()
	var ball: Ball = _level().ball
	assert_bool(loop.is_running).is_true()
	assert_int(loop.get_status()).is_equal(LevelGameState.Status.READY)
	assert_vector(ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_bool(ball.is_at_rest).is_true()


func test_where_the_game_cannot_close_holing_out_starts_the_hole_again() -> void:
	_game.can_close = false
	add_child(_game)
	var loop: LevelGameLoop = _game.get_active()
	# Shapes added to the tree answer queries after a physics frame (#21).
	await get_tree().physics_frame

	await _hole_out()
	await await_signal_on(loop, "ended", [LevelGameLoop.HOLED, {}], END_TIMEOUT)

	assert_array(_finishes).is_empty()
	assert_object(_game.get_active()).is_same(loop)
	assert_bool(loop.is_running).is_true()
	assert_int(loop.get_status()).is_equal(LevelGameState.Status.READY)
	assert_vector(_level().ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_bool(_level().ball.is_at_rest).is_true()


func test_where_the_game_can_close_holing_out_finishes_it() -> void:
	_game.can_close = true
	add_child(_game)
	# Closing the game would end the test run.
	_game.finished.disconnect(get_tree().quit)
	var loop: LevelGameLoop = _game.get_active()
	await get_tree().physics_frame

	await _hole_out()
	await await_signal_on(loop, "ended", [LevelGameLoop.HOLED, {}], END_TIMEOUT)

	assert_int(_finishes.size()).is_equal(1)
	assert_bool(loop.is_running).is_false()


func _level() -> Level:
	return _game.get_active().get_node("%Level")


func _on_the_tee() -> Vector3:
	return _level().course.tee.ball_position(_level().ball.config.radius)


## A slow shot from beside the cup, followed until the ball rests in it.
func _hole_out() -> void:
	var ball: Ball = _level().ball
	var cup: Cup = _level().course.cup
	ball.place_at(cup.global_position + Vector3(RUN_UP, ball.config.radius, 0.0))
	ball.shoot(Vector3.LEFT * SLOW)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)


func _within() -> Vector3:
	return Vector3.ONE * TOLERANCE
