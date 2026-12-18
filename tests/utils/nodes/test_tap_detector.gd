extends GdUnitTestSuite
## TapDetector, driven with simulated touches on a clock the test sets: a quick tap of several
## fingers is reported with how many; a slow, moved, cancelled or switched-off one is not.
## FLOW-03, ARC-11.

const Fixture := preload("res://tests/utils/nodes/test_tap_detector_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
## Comfortably inside the tap time.
const QUICK: float = 0.05
const CENTRE: Vector2 = Vector2(200.0, 400.0)

var _screen: FakeTouchScreen
var _detector: Fixture
var _config: InputConfig
var _taps: Array[int]


func before_test() -> void:
	_config = InputConfig.new()
	_detector = auto_free(Fixture.new())
	_detector.config = _config
	add_child(_detector)
	_screen = FakeTouchScreen.new(_detector.get_viewport())
	_taps = []
	_detector.tapped.connect(func(finger_count: int) -> void: _taps.append(finger_count))


func test_a_quick_tap_of_several_fingers_reports_how_many() -> void:
	_tap(3)

	assert_array(_taps).contains_exactly([3])


func test_a_single_finger_is_not_a_tap() -> void:
	_tap(1)

	assert_array(_taps).is_empty()


func test_fingers_lifted_after_the_tap_time_make_no_tap() -> void:
	_press(2)

	_detector.time += _config.tap_time + QUICK
	_release(2)

	assert_array(_taps).is_empty()


func test_fingers_that_move_make_no_tap() -> void:
	var width: float = _detector.get_viewport().get_visible_rect().size.x
	_press(2)

	_screen.drag(0, CENTRE + Vector2(_config.tap_distance * width + 10.0, 0.0))
	_release(2)

	assert_array(_taps).is_empty()


func test_turned_off_it_reports_no_tap() -> void:
	_detector.enabled = false

	_tap(2)

	assert_array(_taps).is_empty()


func test_a_touch_cancelled_by_the_system_makes_no_tap() -> void:
	_press(2)

	_screen.cancel(0)
	_screen.release(1)

	assert_array(_taps).is_empty()


func test_a_lost_lift_does_not_block_later_taps() -> void:
	_screen.press(5, CENTRE)
	_detector.time += _config.tap_time + QUICK

	_tap(2)

	assert_array(_taps).contains_exactly([2])


## Presses [param count] fingers side by side.
func _press(count: int) -> void:
	for finger: int in count:
		_screen.press(finger, CENTRE + Vector2(60.0 * finger, 0.0))


func _release(count: int) -> void:
	for finger: int in count:
		_screen.release(finger)


## Presses and quickly lifts [param count] fingers.
func _tap(count: int) -> void:
	_press(count)
	_detector.time += QUICK
	_release(count)
