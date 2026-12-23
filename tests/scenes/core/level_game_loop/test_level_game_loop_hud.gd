extends GdUnitTestSuite
## LevelGameLoop's HUD: shots fired without a screen at the real level loop, on the Tower
## Stair. The HUD shows each shot and the time since the first one; a reset puts both back
## to zero; a holed ball gets the HUD's holed mark, and a reset takes it away. FLOW-03,
## FLOW-05, HUD-01, ARC-14.

const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/level_game_loop.tscn"
)
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s (#21).
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
## Long enough for any shot of these tests to finish.
const MAX_STEPS: int = 1200
## How far from the cup the shot at it starts, on the island green's open side.
const RUN_UP: float = 0.1
const SLOW: float = 0.6
## Physics steps enough for a second of the hole's time to go by, and not two.
const OVER_A_SECOND: int = 70
const NO_TIME: String = "0:00"

var _loop: LevelGameLoop
var _ball: Ball
var _cup: Cup
var _shots: RollingText
var _time: RollingText
var _shot_icon: TextureRect


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_loop = LEVEL_GAME_LOOP.instantiate()
	add_child(_loop)
	auto_free(_loop)
	var level: Level = _loop.get_node("%Level")
	_ball = level.ball
	_cup = level.course.cup
	var hud: LevelGameHud = _loop.get_node("%LevelGameHud")
	_shots = hud.get_node("%Shots")
	_time = hud.get_node("%Time")
	_shot_icon = hud.get_node("%ShotIcon")
	_loop.controller.enabled = true
	_loop.start()
	# Shapes added to the tree answer queries after a physics frame (#21).
	await get_tree().physics_frame


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_hud_starts_with_no_shot_and_no_time() -> void:
	assert_str(_shots.text).is_equal("0")
	assert_str(_time.text).is_equal(NO_TIME)


func test_the_time_waits_on_the_hud_for_the_first_shot() -> void:
	await _step(OVER_A_SECOND)

	assert_str(_time.text).is_equal(NO_TIME)


func test_each_shot_shows_on_the_hud() -> void:
	_ball.shoot(Vector3.LEFT * SLOW)
	await _step_until_rest()

	_ball.shoot(Vector3.LEFT * SLOW)

	assert_str(_shots.text).is_equal("2")


func test_the_time_shows_on_the_hud_after_the_first_shot() -> void:
	_ball.shoot(Vector3.LEFT * SLOW)

	await _step(OVER_A_SECOND)

	assert_str(_time.text).is_equal("0:01")


func test_a_reset_puts_the_hud_back_to_zero() -> void:
	_ball.shoot(Vector3.LEFT * SLOW)
	await _step(OVER_A_SECOND)

	_loop.reset()

	assert_str(_shots.text).is_equal("0")
	assert_str(_time.text).is_equal(NO_TIME)


func test_a_holed_ball_gets_the_holed_mark_until_a_reset() -> void:
	var shot_icon: Texture2D = _shot_icon.texture
	_ball.place_at(_cup.global_position + Vector3.RIGHT * RUN_UP + _on_the_floor())

	_ball.shoot(Vector3.LEFT * SLOW)
	await _step_until_rest()

	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.HOLED)
	assert_object(_shot_icon.texture).is_not_same(shot_icon)

	_loop.reset()

	assert_object(_shot_icon.texture).is_same(shot_icon)


func _on_the_floor() -> Vector3:
	return Vector3.UP * _ball.config.radius


## Steps until the ball is at rest. A ball that never comes to rest fails the test.
func _step_until_rest() -> void:
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)


func _step(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
