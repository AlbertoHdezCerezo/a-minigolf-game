extends GdUnitTestSuite
## Ball, held where it is and let go again: in the middle of a roll it waits, is not at rest, and
## then ends where it would have; at rest it stays so and can be shot. FLOW-09.

const Fixture := preload("res://tests/scenes/core/world/ball/test_ball_fixture.gd")
const BALL_SCENE: PackedScene = preload("res://scenes/core/world/ball/ball.tscn")
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1200
const WITHIN: Vector3 = Vector3.ONE * 0.001
## The step it is held in and the one it is let go in are not whole.
const ABOUT: Vector3 = Vector3.ONE * 0.03
const SHOT: Vector3 = Vector3.RIGHT * 0.8

var _ball: Ball
var _rests: Array[bool] = []


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_rests = []
	var hole: Fixture = auto_free(Fixture.new())
	add_child(hole)
	hole.add_floor(Vector3.ZERO, Vector2(6.0, 2.0))
	_ball = BALL_SCENE.instantiate()
	_ball.config = BallConfig.new()
	hole.add_child(_ball)
	_ball.came_to_rest.connect(func() -> void: _rests.append(true))


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_held_in_the_middle_of_a_roll_it_waits_and_ends_where_it_would_have() -> void:
	_shoot()
	await _step_until_rest()
	var usual: Vector3 = _ball.global_position

	_shoot()
	_rests.clear()
	await _step(5)
	_ball.is_held = true
	var at: Vector3 = _ball.global_position
	await _step(STEPS_PER_SECOND * 2)

	assert_vector(_ball.global_position).is_equal_approx(at, WITHIN)
	assert_bool(_ball.is_at_rest).is_false()
	assert_array(_rests).is_empty()

	_ball.is_held = false
	await _step_until_rest()

	assert_vector(_ball.global_position).is_equal_approx(usual, ABOUT)


func test_held_at_rest_it_stays_at_rest_and_can_be_shot() -> void:
	_ball.place_at(Vector3(0.0, _ball.config.radius, 0.0))
	await _step(5)
	_ball.is_held = true
	await _step(5)
	_ball.is_held = false
	await _step(5)
	assert_bool(_ball.is_at_rest).is_true()

	_ball.shoot(SHOT)
	await _step_until_rest()

	assert_float(_ball.global_position.x).is_greater(0.2)


func _shoot() -> void:
	_ball.place_at(Vector3(-2.0, _ball.config.radius, 0.0))
	_ball.shoot(SHOT)


func _step(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _step_until_rest() -> void:
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)
