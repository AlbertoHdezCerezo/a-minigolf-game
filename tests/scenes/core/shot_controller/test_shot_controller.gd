extends GdUnitTestSuite
## ShotController in the level, driven by fingers on a pretend touch screen: a pull-back past
## the cancel distance shoots the ball the other way, a release inside it cancels, a drag on a
## moving ball does nothing, a drag anywhere on screen aims like one on the ball, config changes
## apply at once, and a cancelled drag, a reset or a ball that moves drop the aim. With a dive
## time, moved on by hand, the ball is shot that long after the release, and a reset or a ball
## that moved meanwhile drops the shot. With shooting off in the level, a pull-back does
## nothing and the shot being aimed is dropped. SHOT-01, SHOT-02, SHOT-03, SHOT-08, FLOW-02,
## FLOW-03, DBG-01, ARC-12.

const RouterFixture := preload("res://tests/lib/drag_input/test_drag_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")
const PHONE: Vector2i = Vector2i(402, 874)
const TOLERANCE: float = 0.001
## A pixel of the screen is a few millimetres of the hole.
const PIXEL: float = 0.01
const FINGER: int = 0
const DIVE_TIME: float = 0.1

var _screen: SubViewport
var _level: Level
var _controller: ShotController
var _router: RouterFixture
var _touch: FakeTouchScreen
var _started: Array[Vector3] = []
var _changed: Array[float] = []
var _pulls: Array[Vector3] = []
var _fired: Array[Vector3] = []
var _cancels: Array[bool] = []
var _released: Array[Vector3] = []


func before_test() -> void:
	_screen = auto_free(SubViewport.new())
	_screen.size = PHONE
	add_child(_screen)
	_level = auto_free(LEVEL_SCENE.instantiate())
	_screen.add_child(_level)
	_level.open_file("res://resources/core/levels/tower_stair.json")
	_router = auto_free(RouterFixture.new())
	_router.config = InputConfig.new()
	_screen.add_child(_router)
	Draggable.connect_all_in(_level, _router)
	_touch = FakeTouchScreen.new(_screen)
	_controller = _level.get_node(^"%ShotController")
	_controller.config = ShotConfig.new()
	_controller.config.cancel_distance = 0.08
	_controller.config.max_power_distance = 0.5
	_controller.config.power_exponent = 1.0
	_controller.config.max_speed = 4.0
	_controller.config.dive_time = 0.0
	_started = []
	_changed = []
	_pulls = []
	_fired = []
	_cancels = []
	_released = []
	_controller.shot_released.connect(func(aim: AimData) -> void: _released.append(aim.velocity))
	_controller.aim_started.connect(func(aim: AimData) -> void: _started.append(aim.pull))
	_controller.aim_changed.connect(func(aim: AimData) -> void: _changed.append(aim.power))
	_controller.aim_changed.connect(func(aim: AimData) -> void: _pulls.append(aim.pull))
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


func test_a_drag_anywhere_on_screen_aims_by_how_far_it_moved() -> void:
	var away: Vector3 = _level.ball.global_position + Vector3(0.4, 0.0, 0.3)

	_touch.press(FINGER, _on_screen(away))
	_touch.drag(FINGER, _on_screen(away + Vector3.RIGHT * 0.3))

	assert_int(_started.size()).is_equal(1)
	assert_vector(_pulls[-1]).is_equal_approx(Vector3.RIGHT * 0.3, _within(TOLERANCE))


func test_a_drag_away_from_the_ball_shoots_like_one_on_it() -> void:
	var away: Vector3 = _level.ball.global_position + Vector3(0.4, 0.0, 0.3)

	_touch.press(FINGER, _on_screen(away))
	_touch.drag(FINGER, _on_screen(away + Vector3.RIGHT * 0.5))
	_touch.release(FINGER)

	assert_vector(_fired[0]).is_equal_approx(Vector3.LEFT * 4.0, _within(TOLERANCE))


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


func test_with_shooting_off_a_pull_back_aims_and_shoots_nothing() -> void:
	_level.set_shooting_enabled(false)

	_pull_back(Vector3.RIGHT * 0.3)
	_touch.release(FINGER)

	assert_array(_started).is_empty()
	assert_array(_fired).is_empty()
	assert_bool(_level.ball.is_at_rest).is_true()


func test_turning_shooting_off_while_aiming_drops_the_shot() -> void:
	_pull_back(Vector3.RIGHT * 0.3)

	_level.set_shooting_enabled(false)
	_touch.release(FINGER)

	assert_array(_fired).is_empty()
	assert_int(_cancels.size()).is_equal(1)


func test_with_shooting_back_on_a_pull_back_shoots_again() -> void:
	_level.set_shooting_enabled(false)
	_level.set_shooting_enabled(true)

	_pull_back(Vector3.RIGHT * 0.3)
	_touch.release(FINGER)

	assert_int(_fired.size()).is_equal(1)


func test_a_ball_that_moves_while_aiming_cancels_the_shot_on_release() -> void:
	_pull_back(Vector3.RIGHT * 0.3)

	_level.ball.shoot(Vector3.FORWARD * 0.5)
	_touch.release(FINGER)

	assert_vector(_level.ball.linear_velocity).is_equal_approx(
		Vector3.FORWARD * 0.5, _within(TOLERANCE)
	)
	assert_array(_fired).is_empty()
	assert_int(_cancels.size()).is_equal(1)


func test_a_released_shot_is_fired_when_the_dive_is_over_not_before() -> void:
	_controller.config.dive_time = DIVE_TIME
	_pull_back(Vector3.RIGHT * 0.29)

	_touch.release(FINGER)
	_controller._physics_process(DIVE_TIME * 0.5)

	assert_int(_released.size()).is_equal(1)
	assert_bool(_controller.is_diving()).is_true()
	assert_bool(_level.ball.is_at_rest).is_true()
	assert_array(_fired).is_empty()

	_controller._physics_process(DIVE_TIME * 0.6)

	assert_bool(_controller.is_diving()).is_false()
	assert_bool(_level.ball.is_at_rest).is_false()
	assert_int(_fired.size()).is_equal(1)
	assert_vector(_fired[0]).is_equal_approx(_released[0], _within(TOLERANCE))
	assert_array(_cancels).is_empty()


func test_a_drag_during_the_dive_does_nothing() -> void:
	_controller.config.dive_time = DIVE_TIME
	_pull_back(Vector3.RIGHT * 0.29)
	_touch.release(FINGER)
	_router.time += 1.0  # not a double press: that would turn the view

	_pull_back(Vector3.BACK * 0.4)
	_touch.release(FINGER)
	_controller._physics_process(DIVE_TIME)

	assert_int(_started.size()).is_equal(1)
	assert_int(_fired.size()).is_equal(1)
	assert_vector(_fired[0]).is_equal_approx(Vector3.LEFT * 2.0, _within(0.05))


func test_a_reset_during_the_dive_drops_the_shot() -> void:
	_controller.config.dive_time = DIVE_TIME
	_pull_back(Vector3.RIGHT * 0.3)
	_touch.release(FINGER)

	_level.reset()
	_controller._physics_process(DIVE_TIME)

	assert_bool(_controller.is_diving()).is_false()
	assert_bool(_level.ball.is_at_rest).is_true()
	assert_array(_fired).is_empty()
	assert_int(_cancels.size()).is_equal(1)


func test_a_ball_that_moves_during_the_dive_is_not_shot() -> void:
	_controller.config.dive_time = DIVE_TIME
	_pull_back(Vector3.RIGHT * 0.3)
	_touch.release(FINGER)

	_level.ball.shoot(Vector3.FORWARD * 0.5)
	_controller._physics_process(DIVE_TIME)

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
