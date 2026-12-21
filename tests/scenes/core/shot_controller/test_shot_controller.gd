extends GdUnitTestSuite
## ShotController in the level, driven by fingers on a pretend touch screen: a pull-back past
## the cancel distance shoots the ball the other way, a release inside it cancels, a drag on a
## moving ball does nothing, the ball is grabbed at least a fingertip wide, config changes
## apply at once, and a cancelled drag, a reset or a ball that moves drop the aim. SHOT-01,
## SHOT-02, SHOT-03, FLOW-03, DBG-01, ARC-12.

const RouterFixture := preload("res://tests/utils/nodes/test_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")
const PHONE: Vector2i = Vector2i(402, 874)
const TOLERANCE: float = 0.001
## A pixel of the screen is a few millimetres of the hole.
const PIXEL: float = 0.01
const FINGER: int = 0

var _screen: SubViewport
var _level: Level
var _controller: ShotController
var _router: RouterFixture
var _touch: FakeTouchScreen
var _started: Array[Vector3] = []
var _changed: Array[float] = []
var _fired: Array[Vector3] = []
var _cancels: Array[bool] = []


func before_test() -> void:
	_screen = auto_free(SubViewport.new())
	_screen.size = PHONE
	add_child(_screen)
	_level = auto_free(LEVEL_SCENE.instantiate())
	_screen.add_child(_level)
	_router = auto_free(RouterFixture.new())
	_router.config = InputConfig.new()
	_screen.add_child(_router)
	_touch = FakeTouchScreen.new(_screen)
	var shot_drag: Draggable3D = _level.ball.get_node(^"%ShotDrag")
	shot_drag.input_config = _router.config
	_controller = _level.get_node(^"%ShotController")
	_controller.config = ShotConfig.new()
	_controller.config.cancel_distance = 0.08
	_controller.config.max_power_distance = 0.5
	_controller.config.power_exponent = 1.0
	_controller.config.max_speed = 4.0
	_started = []
	_changed = []
	_fired = []
	_cancels = []
	_controller.aim_started.connect(func(aim: AimData) -> void: _started.append(aim.pull))
	_controller.aim_changed.connect(func(aim: AimData) -> void: _changed.append(aim.power))
	_controller.shot_fired.connect(func(aim: AimData) -> void: _fired.append(aim.velocity))
	_controller.aim_cancelled.connect(func() -> void: _cancels.append(true))


func test_a_pull_back_past_the_cancel_distance_shoots_the_ball_the_other_way() -> void:
	_pull_back(Vector3.RIGHT * 0.29)
	_touch.release(FINGER)

	# Half way from the cancel distance to the max-power distance: half the maximum speed.
	assert_vector(_level.ball.linear_velocity).is_equal_approx(Vector3.LEFT * 2.0, _within(0.05))
	assert_bool(_level.ball.is_at_rest).is_false()
	assert_int(_fired.size()).is_equal(1)
	assert_vector(_fired[0]).is_equal_approx(_level.ball.linear_velocity, _within(TOLERANCE))
	assert_array(_cancels).is_empty()


func test_a_pull_beyond_the_max_power_distance_shoots_at_the_maximum_speed() -> void:
	_pull_back(Vector3.BACK * 0.9)
	_touch.release(FINGER)

	assert_vector(_level.ball.linear_velocity).is_equal_approx(Vector3.FORWARD * 4.0, _within(0.05))


func test_a_release_inside_the_cancel_distance_cancels_and_the_ball_stays() -> void:
	_pull_back(Vector3.RIGHT * 0.04)
	_touch.release(FINGER)

	assert_bool(_level.ball.is_at_rest).is_true()
	assert_vector(_level.ball.linear_velocity).is_equal(Vector3.ZERO)
	assert_array(_fired).is_empty()
	assert_int(_cancels.size()).is_equal(1)


func test_pulling_out_and_back_inside_the_cancel_distance_cancels() -> void:
	_pull_back(Vector3.RIGHT * 0.4)
	_touch.drag(FINGER, _on_screen(_level.ball.global_position + Vector3.RIGHT * 0.04))
	_touch.release(FINGER)

	assert_bool(_level.ball.is_at_rest).is_true()
	assert_array(_fired).is_empty()
	assert_int(_cancels.size()).is_equal(1)


func test_aiming_reports_the_pull_as_the_finger_moves() -> void:
	_pull_back(Vector3.RIGHT * 0.29)

	assert_int(_started.size()).is_equal(1)
	assert_vector(_started[0]).is_equal_approx(Vector3.ZERO, _within(PIXEL))
	assert_int(_changed.size()).is_equal(1)
	assert_float(_changed[0]).is_equal_approx(0.5, 0.02)


func test_a_drag_that_starts_while_the_ball_moves_does_nothing() -> void:
	_level.ball.shoot(Vector3.LEFT * 0.5)

	_pull_back(Vector3.RIGHT * 0.3)
	_touch.release(FINGER)

	assert_vector(_level.ball.linear_velocity).is_equal_approx(
		Vector3.LEFT * 0.5, _within(TOLERANCE)
	)
	assert_array(_started).is_empty()
	assert_array(_fired).is_empty()
	assert_array(_cancels).is_empty()


func test_a_press_next_to_the_ball_within_a_fingertip_still_grabs_it() -> void:
	var ball: Vector2 = _on_screen(_level.ball.global_position)
	var edge: Vector2 = _on_screen(
		_level.ball.global_position + _camera().global_basis.x * _level.ball.config.radius
	)
	var fingertip: float = _router.config.min_touch_size * PHONE.x / 2.0
	var beside: Vector2 = ball + Vector2(0.9 * fingertip, 0.0)

	assert_float(ball.distance_to(beside)).is_greater(ball.distance_to(edge))
	_touch.press(FINGER, beside)

	assert_int(_started.size()).is_equal(1)


func test_a_ball_bigger_than_a_fingertip_is_grabbed_out_to_its_edge() -> void:
	_level.ball.config.set_value(&"radius", 0.3)
	var ball: Vector2 = _on_screen(_level.ball.global_position)
	var inside: Vector2 = _on_screen(_level.ball.global_position + _camera().global_basis.x * 0.27)
	var fingertip: float = _router.config.min_touch_size * PHONE.x / 2.0

	assert_float(ball.distance_to(inside)).is_greater(fingertip)
	_touch.press(FINGER, inside)

	assert_int(_started.size()).is_equal(1)


func test_a_press_away_from_the_ball_does_not_aim() -> void:
	_touch.press(FINGER, _on_screen(_level.ball.global_position) + Vector2(0.0, 200.0))
	_touch.drag(FINGER, _on_screen(_level.ball.global_position) + Vector2(0.0, 300.0))
	_touch.release(FINGER)

	assert_array(_started).is_empty()
	assert_bool(_level.ball.is_at_rest).is_true()


func test_a_changed_config_value_changes_the_next_shot() -> void:
	_controller.config.set_value(&"max_speed", 1.0)

	_pull_back(Vector3.RIGHT * 0.9)
	_touch.release(FINGER)

	assert_vector(_level.ball.linear_velocity).is_equal_approx(Vector3.LEFT, _within(0.05))


func test_a_cancelled_drag_cancels_the_shot() -> void:
	_pull_back(Vector3.RIGHT * 0.3)

	_router.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)

	assert_bool(_level.ball.is_at_rest).is_true()
	assert_array(_fired).is_empty()
	assert_int(_cancels.size()).is_equal(1)


func test_a_reset_while_aiming_cancels_the_shot() -> void:
	_pull_back(Vector3.RIGHT * 0.3)

	_level.reset()
	_touch.release(FINGER)

	assert_bool(_level.ball.is_at_rest).is_true()
	assert_array(_fired).is_empty()
	assert_int(_cancels.size()).is_equal(1)


func test_a_ball_that_moves_while_aiming_cancels_the_shot_on_release() -> void:
	_pull_back(Vector3.RIGHT * 0.3)

	_level.ball.shoot(Vector3.FORWARD * 0.5)
	_touch.release(FINGER)

	assert_vector(_level.ball.linear_velocity).is_equal_approx(
		Vector3.FORWARD * 0.5, _within(TOLERANCE)
	)
	assert_array(_fired).is_empty()
	assert_int(_cancels.size()).is_equal(1)


## Presses on the ball and drags to `pull` metres from its centre, on its horizontal plane.
func _pull_back(pull: Vector3) -> void:
	_touch.press(FINGER, _on_screen(_level.ball.global_position))
	_touch.drag(FINGER, _on_screen(_level.ball.global_position + pull))


func _on_screen(point: Vector3) -> Vector2:
	return ScreenProjection.world_to_screen(_camera(), point)


func _camera() -> Camera3D:
	return _screen.get_camera_3d()


func _within(tolerance: float) -> Vector3:
	return Vector3(tolerance, tolerance, tolerance)
