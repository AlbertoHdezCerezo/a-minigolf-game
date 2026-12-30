extends GdUnitTestSuite
## Ball and its ready pulse: the Ball scene on a floor built in code, told it is ready, shot
## and placed, checked by whether its ready pulse plays. The pulse itself has its own spec.
## BALL-09, ARC-09.

const Fixture := preload("res://tests/scenes/core/world/ball/test_ball_fixture.gd")
const BALL_SCENE: PackedScene = preload("res://scenes/core/world/ball/ball.tscn")
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
## Long enough for the shot of these tests to finish.
const MAX_STEPS: int = 1200
const TOLERANCE: float = 0.0001

var _ball: Ball
var _pulse: BallReadyPulseFeedbackChannel
var _mesh: MeshInstance3D


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	var hole: Fixture = auto_free(Fixture.new())
	add_child(hole)
	hole.add_floor(Vector3.ZERO, Vector2(4.0, 2.0))
	_ball = BALL_SCENE.instantiate()
	_ball.config = BallConfig.new()
	hole.add_child(_ball)
	_pulse = _ball.get_node("Feedback/Ready/ReadyPulse")
	_mesh = _ball.get_node("%Mesh")
	_ball.place_at(_on_floor(0.0))
	# Shapes added to the tree answer queries after a physics frame (#21).
	await get_tree().physics_frame


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_a_ball_at_rest_told_it_is_ready_plays_its_ready_pulse() -> void:
	_ball.show_ready()

	assert_bool(_pulse.is_playing()).is_true()


func test_a_ball_that_comes_to_rest_plays_no_ready_pulse_by_itself() -> void:
	_ball.shoot(Vector3.RIGHT * 0.5)

	await _step_until_rest()

	assert_bool(_pulse.is_playing()).is_false()


func test_a_moving_ball_told_it_is_ready_plays_no_ready_pulse() -> void:
	_ball.shoot(Vector3.RIGHT * 1.0)

	_ball.show_ready()

	assert_bool(_pulse.is_playing()).is_false()


func test_a_shot_ends_the_ready_pulse_and_leaves_the_ball_its_own_size() -> void:
	_ball.show_ready()
	_pulse._process(0.08)

	_ball.shoot(Vector3.RIGHT * 1.0)

	assert_bool(_pulse.is_playing()).is_false()
	var size: float = _mesh.get_instance_shader_parameter(&"pop_size")
	assert_float(size).is_equal_approx(1.0, TOLERANCE)


func test_placing_the_ball_ends_the_ready_pulse() -> void:
	_ball.show_ready()

	_ball.place_at(_on_floor(1.0))

	assert_bool(_pulse.is_playing()).is_false()


func test_the_pulse_pops_a_ball_of_the_configs_size() -> void:
	_ball.config.set_value(&"radius", 0.03)

	assert_float(_pulse.ball_radius).is_equal_approx(0.03, TOLERANCE)


func _on_floor(x: float) -> Vector3:
	return Vector3(x, _ball.config.radius, 0.0)


## Steps until the ball is at rest. A ball that never comes to rest fails the test.
func _step_until_rest() -> void:
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)
