extends GdUnitTestSuite
## PinchDetector, driven with simulated touches, wheel notches and trackpad gestures: two
## fingers that move report how much they spread; a tap, one finger or three do not; a pinch
## cut short ends; the wheel and the trackpad are each a whole short pinch. SCN-08, PLAT-01,
## ARC-11.

const Fixture := preload("res://tests/utils/nodes/test_pinch_detector_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const LEFT: Vector2 = Vector2(150.0, 400.0)
const RIGHT: Vector2 = Vector2(250.0, 400.0)
const TOLERANCE: float = 0.001
## Comfortably past the distance that starts a pinch.
const START: Vector2 = Vector2(0.0, 40.0)

var _screen: FakeTouchScreen
var _detector: Fixture
var _config: InputConfig
var _factors: Array[float]
var _ends: Array[bool]


func before_test() -> void:
	_config = InputConfig.new()
	_detector = auto_free(Fixture.new())
	_detector.config = _config
	add_child(_detector)
	_screen = FakeTouchScreen.new(_detector.get_viewport())
	_factors = []
	_ends = []
	_detector.pinched.connect(func(factor: float) -> void: _factors.append(factor))
	_detector.pinch_ended.connect(func() -> void: _ends.append(true))


func test_fingers_moving_apart_report_how_much_they_spread() -> void:
	_start_pinch()

	_screen.drag(1, RIGHT + START + Vector2(100.0, 0.0))

	assert_float(_factors[-1]).is_equal_approx(2.0, TOLERANCE)


func test_fingers_moving_together_report_no_spread() -> void:
	_start_pinch()

	_screen.drag(0, LEFT + START + Vector2(0.0, 30.0))
	_screen.drag(1, RIGHT + START + Vector2(0.0, 30.0))

	assert_float(_factors[-2] * _factors[-1]).is_equal_approx(1.0, TOLERANCE)


func test_the_move_that_starts_a_pinch_is_not_reported() -> void:
	_start_pinch()

	assert_array(_factors).is_empty()


func test_two_fingers_that_barely_move_are_no_pinch() -> void:
	var width: float = _detector.get_viewport().get_visible_rect().size.x
	_screen.press(0, LEFT)
	_screen.press(1, RIGHT)

	_screen.drag(1, RIGHT + Vector2(_config.tap_distance * width * 0.5, 0.0))
	_screen.release(0)
	_screen.release(1)

	assert_array(_factors).is_empty()
	assert_array(_ends).is_empty()


func test_one_finger_is_no_pinch() -> void:
	_screen.press(0, LEFT)

	_screen.drag(0, LEFT + START)
	_screen.drag(0, LEFT + START * 2.0)

	assert_array(_factors).is_empty()


func test_a_lifted_finger_ends_the_pinch() -> void:
	_start_pinch()
	_screen.drag(1, RIGHT + START + Vector2(50.0, 0.0))

	_screen.release(1)
	_screen.drag(0, LEFT + START * 3.0)

	assert_array(_ends).has_size(1)
	assert_array(_factors).has_size(1)


func test_a_third_finger_ends_the_pinch() -> void:
	_start_pinch()

	_screen.press(2, Vector2(200.0, 600.0))
	_screen.drag(1, RIGHT + START + Vector2(50.0, 0.0))

	assert_array(_ends).has_size(1)
	assert_array(_factors).is_empty()


func test_a_touch_the_system_takes_away_ends_the_pinch() -> void:
	_start_pinch()

	_screen.cancel(1)

	assert_array(_ends).has_size(1)


func test_losing_the_focus_pausing_or_being_turned_off_ends_the_pinch() -> void:
	for what: int in [
		Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_PAUSED
	]:
		_start_pinch()
		_detector.notification(what)
	_start_pinch()

	_detector.process_mode = Node.PROCESS_MODE_DISABLED

	assert_array(_ends).has_size(3)


func test_a_wheel_notch_is_a_whole_pinch() -> void:
	_turn_wheel(MOUSE_BUTTON_WHEEL_UP)
	_detector.time += 1.0
	_turn_wheel(MOUSE_BUTTON_WHEEL_DOWN)

	assert_float(_factors[0]).is_equal_approx(_config.wheel_zoom_step, TOLERANCE)
	assert_float(_factors[1]).is_equal_approx(1.0 / _config.wheel_zoom_step, TOLERANCE)
	assert_array(_ends).has_size(2)


func test_a_burst_of_wheel_notches_zooms_no_faster_than_a_wheel() -> void:
	_turn_wheel(MOUSE_BUTTON_WHEEL_UP)
	_factors.clear()

	for _notch: int in 10:
		_detector.time += _config.wheel_notch_time / 10.0
		_turn_wheel(MOUSE_BUTTON_WHEEL_UP)

	var zoomed: float = 1.0
	for factor: float in _factors:
		zoomed *= factor
	assert_float(zoomed).is_equal_approx(_config.wheel_zoom_step, TOLERANCE)


func test_a_trackpad_pinch_is_a_whole_pinch() -> void:
	var magnify := InputEventMagnifyGesture.new()
	magnify.factor = 1.25

	_detector.get_viewport().push_input(magnify, true)

	assert_float(_factors[0]).is_equal_approx(1.25, TOLERANCE)
	assert_array(_ends).has_size(1)


func test_a_trackpad_scroll_up_zooms_in() -> void:
	var pan := InputEventPanGesture.new()
	pan.delta = Vector2(0.0, -2.0)

	_detector.get_viewport().push_input(pan, true)

	assert_float(_factors[0]).is_equal_approx(pow(_config.wheel_zoom_step, 2.0), TOLERANCE)
	assert_array(_ends).has_size(1)


func test_the_wheel_is_ignored_while_a_finger_is_down() -> void:
	_screen.press(0, LEFT)

	_turn_wheel(MOUSE_BUTTON_WHEEL_UP)

	assert_array(_factors).is_empty()


## Puts two fingers down and moves both far enough to start a pinch.
func _start_pinch() -> void:
	_screen.press(0, LEFT)
	_screen.press(1, RIGHT)
	_screen.drag(0, LEFT + START)
	_screen.drag(1, RIGHT + START)
	_factors.clear()


func _turn_wheel(button_index: MouseButton) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = button_index
	button.position = LEFT
	button.pressed = true
	_detector.get_viewport().push_input(button, true)
