extends GdUnitTestSuite
## LevelGameLoop's pause: its button stops the ball, also in the middle of a roll, and the clock;
## the ball goes on as it moved; a drag closes the pause and already aims; the stickers start the
## level again or leave it; a pull that ends on the button pauses nothing; and the best scores
## come from the record the level is started with. FLOW-06, FLOW-09, HUD-04, ARC-38.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/play/level_game_loop/level_game_loop.tscn"
)
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1200
const A_WHILE: int = 60
const SHORT: float = 0.1
const FAR: float = 0.8
const WITHIN: Vector3 = Vector3.ONE * 0.001
const ON_THE_LEVEL: Vector2 = Vector2(200.0, 200.0)
const PULL: Vector2 = Vector2(0.0, 80.0)

var _device: PretendDevice
var _loop: LevelGameLoop
var _ball: Ball
var _pause: PauseLoop
var _touch: FakeTouchScreen
var _said: Array[LevelProgress] = []
var _ends: Array[StringName] = []


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_said = []
	_ends = []
	_loop = auto_free(LEVEL_GAME_LOOP.instantiate())
	add_child(_loop)
	_loop.has_focus = true
	_loop.start()
	_loop.progressed.connect(func(progress: LevelProgress) -> void: _said.append(progress))
	_loop.ended.connect(func(outcome: StringName, _data: Dictionary) -> void: _ends.append(outcome))
	_ball = _loop.hole.ball
	_pause = _loop.get_node(^"%PauseLoop")
	_touch = FakeTouchScreen.new(get_viewport())
	await _step(2)


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_button_pauses_the_level_and_only_the_pause_answers() -> void:
	_touch.tap(0, _on_the_button())

	assert_bool(_pause.is_running).is_true()
	assert_bool(_pause.has_focus).is_true()
	assert_bool(_loop.controller.enabled).is_false()


func test_a_rolling_ball_waits_and_then_goes_on_as_it_moved() -> void:
	_ball.shoot(Vector3.FORWARD * FAR)
	await _step(5)
	var velocity: Vector3 = _ball.linear_velocity
	_touch.tap(0, _on_the_button())
	var at: Vector3 = _ball.global_position
	await _step(A_WHILE)

	assert_vector(_ball.global_position).is_equal_approx(at, WITHIN)
	assert_bool(_ball.is_at_rest).is_false()

	_pause.end(PauseLoop.RESUMED)
	assert_vector(_ball.linear_velocity).is_equal_approx(velocity, WITHIN)
	await _step_until_rest()

	assert_float(_ball.global_position.distance_to(at)).is_greater(0.05)


func test_the_clock_waits_while_the_level_is_paused() -> void:
	await _shoot_short()
	_touch.tap(0, _on_the_button())
	await _step(STEPS_PER_SECOND * 3)
	_pause.end(PauseLoop.RESUMED)
	await _shoot_short()

	assert_int(_said[1].shots).is_equal(2)
	assert_float(_said[1].seconds).is_less(_said[0].seconds * 2.0 + 0.5)


func test_a_drag_closes_the_pause_and_already_aims() -> void:
	_touch.tap(0, _on_the_button())
	_touch.press(0, ON_THE_LEVEL)
	_touch.drag(0, ON_THE_LEVEL + PULL)
	_touch.drag(0, ON_THE_LEVEL + PULL * 2.0)

	assert_bool(_pause.is_running).is_false()
	assert_bool(_loop.controller.enabled).is_true()

	_touch.release(0)
	var is_shot: bool = false
	for i: int in A_WHILE:
		await get_tree().physics_frame
		is_shot = is_shot or not _ball.is_at_rest

	assert_bool(is_shot).is_true()


func test_a_shot_on_its_way_to_the_ball_waits_too() -> void:
	_touch.press(0, ON_THE_LEVEL)
	_touch.drag(0, ON_THE_LEVEL + PULL)
	_touch.release(0)
	_touch.tap(0, _on_the_button())
	assert_bool(_pause.is_running).is_true()
	await _step(A_WHILE)
	assert_bool(_ball.is_at_rest).is_true()

	_pause.end(PauseLoop.RESUMED)
	var is_shot: bool = false
	for i: int in A_WHILE:
		await get_tree().physics_frame
		is_shot = is_shot or not _ball.is_at_rest

	assert_bool(is_shot).is_true()


func test_left_with_the_ball_at_rest_it_keeps_the_time_since_the_shot() -> void:
	await _shoot_short()
	await _step(STEPS_PER_SECOND * 2)
	_touch.tap(0, _on_the_button())
	_pause.end(PauseLoop.LEFT)

	assert_int(_said.size()).is_equal(2)
	assert_int(_said[1].shots).is_equal(1)
	assert_float(_said[1].seconds).is_greater(_said[0].seconds + 1.5)


func test_start_again_puts_the_ball_on_the_tee() -> void:
	var tee: Vector3 = _ball.global_position
	_ball.shoot(Vector3.FORWARD * FAR)
	await _step(10)
	_touch.tap(0, _on_the_button())
	_pause.end(PauseLoop.RESTARTED)
	await _step(A_WHILE)

	assert_vector(_ball.global_position).is_equal_approx(tee, WITHIN)
	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.READY)
	assert_bool(_loop.controller.enabled).is_true()
	assert_array(_ends).is_empty()


func test_leaving_ends_the_level_and_the_next_one_is_not_held() -> void:
	_ball.shoot(Vector3.FORWARD * FAR)
	await _step(5)
	_touch.tap(0, _on_the_button())
	_pause.end(PauseLoop.LEFT)

	assert_array(_ends).is_equal([LevelGameLoop.LEFT])
	assert_bool(_loop.hole.is_held).is_false()

	_loop.start()
	await _shoot_short()
	assert_int(_said[-1].shots).is_equal(1)


func test_a_level_started_while_paused_is_not_paused() -> void:
	_touch.tap(0, _on_the_button())
	_loop.start()

	assert_bool(_pause.is_running).is_false()
	assert_bool(_loop.hole.is_held).is_false()
	assert_bool(_loop.controller.enabled).is_true()


func test_a_pull_that_ends_on_the_button_pauses_nothing() -> void:
	_touch.press(0, ON_THE_LEVEL)
	_touch.drag(0, ON_THE_LEVEL + PULL)
	_touch.drag(0, _on_the_button())
	_touch.release(0)

	assert_bool(_pause.is_running).is_false()


func test_the_level_slides_up_for_the_sheet_but_not_with_reduced_motion() -> void:
	var before: float = _ball_on_screen().y
	_touch.tap(0, _on_the_button())
	await _step(A_WHILE)
	assert_float(before - _ball_on_screen().y).is_equal_approx(_loop.pause_lift, 1.0)

	_pause.end(PauseLoop.RESUMED)
	await _step(A_WHILE)
	assert_float(_ball_on_screen().y).is_equal_approx(before, 1.0)

	_device.is_motion_reduced = true
	_touch.tap(0, _on_the_button())
	await _step(A_WHILE)
	assert_float(_ball_on_screen().y).is_equal_approx(before, 1.0)


func test_left_from_its_pause_the_level_stays_up_for_the_menu_to_take_it() -> void:
	_touch.tap(0, _on_the_button())
	await _step(A_WHILE)

	_pause.end(PauseLoop.LEFT)
	await _step(A_WHILE)

	assert_float(_loop.hole.picture_lift).is_equal_approx(_loop.pause_lift, 0.1)


func test_the_best_scores_are_those_of_the_record_it_starts_with() -> void:
	var note: Node3D = _pause.get_node(^"%PauseSheet").get_node(^"%Note")
	_touch.tap(0, _on_the_button())
	assert_bool(note.visible).is_false()

	var record := LevelRecord.new()
	record.add(LevelResult.new(2, 14.0, true))
	_loop.start({LevelGameLoop.RECORD: record})
	_touch.tap(0, _on_the_button())
	assert_bool(note.visible).is_true()


func _on_the_button() -> Vector2:
	var button: Control = _loop.get_node(^"%LevelGameHud").get_node(^"%Pause")
	return button.get_global_rect().get_center()


func _ball_on_screen() -> Vector2:
	return _loop.get_viewport().get_camera_3d().unproject_position(_ball.global_position)


func _shoot_short() -> void:
	_ball.shoot(Vector3.FORWARD * SHORT)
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
