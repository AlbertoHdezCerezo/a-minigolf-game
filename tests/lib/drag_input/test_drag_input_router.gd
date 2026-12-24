extends GdUnitTestSuite
## DragInputRouter, driven with simulated touches on a clock the test sets: it offers each
## drag to the Draggables connected to it and the one that takes it follows it; it says what
## the finger does even when nobody listens; it cancels a drag that can't go on, also when it
## is turned off; it starts no drag while another finger is down; it turns taps off while a
## drag is taken, and measures the speed of a drag on release. SHOT-01, SCN-04, SCN-08,
## PLAT-01, ARC-11.

const Fixture := preload("res://tests/lib/drag_input/test_drag_input_router_fixture.gd")
const TapFixture := preload("res://tests/utils/nodes/test_tap_detector_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const TOLERANCE: float = 0.001
## Comfortably inside the double-press time, the tap time and the velocity window.
const QUICK: float = 0.05
const CENTRE: Vector2 = Vector2(200.0, 400.0)
const OFFERED: StringName = &"offered"
const STARTED: StringName = &"started"
const MOVED: StringName = &"moved"
const ENDED: StringName = &"ended"
const CANCELLED: StringName = &"cancelled"

var _screen: FakeTouchScreen
var _router: Fixture
var _config: InputConfig
var _game: Node


func before_test() -> void:
	_config = InputConfig.new()
	_game = auto_free(Node.new())
	_router = Fixture.new()
	_router.config = _config
	_game.add_child(_router)
	add_child(_game)
	_screen = FakeTouchScreen.new(_router.get_viewport())


# who gets a drag


func test_a_press_drag_and_lift_reach_the_draggable_that_took_it() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))

	_screen.press(0, CENTRE)
	_screen.drag(0, CENTRE + Vector2(30.0, 0.0))
	_screen.release(0)

	assert_array(events).contains_exactly([STARTED, MOVED, ENDED])


func test_two_quick_presses_make_a_double_press() -> void:
	var double: Array[StringName] = _record(_add_draggable(2))
	_screen.tap(0, CENTRE)
	_router.time += QUICK

	_screen.press(0, CENTRE + Vector2(5.0, 5.0))

	assert_array(double).contains_exactly([STARTED])


func test_a_second_press_after_the_double_press_time_is_a_single_press() -> void:
	var double: Array[StringName] = _record(_add_draggable(2))
	_screen.tap(0, CENTRE)
	_router.time += _config.double_press_time + QUICK

	_screen.press(0, CENTRE)

	assert_array(double).is_empty()


func test_the_highest_priority_enabled_draggable_takes_the_drag() -> void:
	var low: Array[StringName] = _record(_add_draggable(1, 0))
	var high: Array[StringName] = _record(_add_draggable(1, 5))
	var disabled: Draggable = _add_draggable(1, 9)
	disabled.enabled = false
	var off: Array[StringName] = _record(disabled)

	_screen.press(0, CENTRE)

	assert_array(high).contains_exactly([STARTED])
	assert_array(low).is_empty()
	assert_array(off).is_empty()


func test_a_draggable_without_this_router_gets_no_drag() -> void:
	var stranger := Draggable.new()
	_game.add_child(stranger)
	var events: Array[StringName] = _record(stranger)

	_screen.press(0, CENTRE)
	_screen.release(0)

	assert_array(events).is_empty()


func test_the_router_says_what_the_finger_does_when_nobody_takes_the_drag() -> void:
	var events: Array[StringName] = []
	var takers: Array[Draggable] = []
	_router.drag_offered.connect(func(_drag: DragData) -> void: events.append(OFFERED))
	_router.drag_started.connect(
		func(drag: DragData) -> void:
			events.append(STARTED)
			takers.append(drag.taker)
	)
	_router.drag_moved.connect(func(_drag: DragData) -> void: events.append(MOVED))
	_router.drag_ended.connect(func(_drag: DragData) -> void: events.append(ENDED))

	_screen.press(0, CENTRE)
	_screen.drag(0, CENTRE + Vector2(30.0, 0.0))
	_screen.release(0)

	assert_array(events).contains_exactly([OFFERED, STARTED, MOVED, ENDED])
	assert_array(takers).contains_exactly([null])


func test_a_drag_reports_how_far_it_moved() -> void:
	var draggable: Draggable = _add_draggable(1)
	var moves: Array[Vector2] = []
	draggable.drag_moved.connect(func(drag: DragData) -> void: moves.append(drag.delta))
	_screen.press(0, CENTRE)

	_screen.drag(0, CENTRE + Vector2(10.0, 0.0))
	_screen.drag(0, CENTRE + Vector2(25.0, 5.0))

	assert_array(moves).contains_exactly([Vector2(10.0, 0.0), Vector2(15.0, 5.0)])


func test_a_touch_on_a_ui_control_reaches_no_draggable() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	var button: Control = auto_free(Control.new())
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.position = CENTRE - Vector2(50.0, 50.0)
	button.size = Vector2(100.0, 100.0)
	_game.add_child(button)

	_screen.press(0, CENTRE)

	assert_array(events).is_empty()


# cancel


func test_a_second_finger_cancels_the_drag_even_on_a_ui_control() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	var button: Control = auto_free(Control.new())
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.position = CENTRE + Vector2(60.0, 0.0)
	button.size = Vector2(100.0, 100.0)
	_game.add_child(button)
	_screen.press(0, CENTRE)

	_screen.press(1, CENTRE + Vector2(80.0, 0.0))
	_screen.release(0)

	assert_array(events).contains_exactly([STARTED, CANCELLED])


func test_a_finger_put_down_while_another_is_still_down_starts_no_drag() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)
	_screen.press(1, CENTRE + Vector2(80.0, 0.0))
	_screen.release(1)
	_router.time += _config.tap_time + QUICK
	events.clear()

	_screen.press(1, CENTRE + Vector2(80.0, 0.0))
	_screen.drag(1, CENTRE + Vector2(80.0, 60.0))
	_screen.release(1)

	assert_array(events).is_empty()


func test_losing_focus_cancels_the_drag() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)

	_router.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_screen.release(0)

	assert_array(events).contains_exactly([STARTED, CANCELLED])


func test_a_touch_cancelled_by_the_system_cancels_the_drag() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)

	_screen.cancel(0)

	assert_array(events).contains_exactly([STARTED, CANCELLED])


func test_a_router_turned_off_cancels_the_drag_and_reads_no_touch() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)

	_router.process_mode = Node.PROCESS_MODE_DISABLED
	_screen.drag(0, CENTRE + Vector2(30.0, 0.0))
	_screen.release(0)
	_screen.press(0, CENTRE)

	assert_array(events).contains_exactly([STARTED, CANCELLED])


func test_a_finger_pressed_again_without_its_lift_starts_afresh() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)

	_screen.press(0, CENTRE + Vector2(100.0, 0.0))

	assert_array(events).contains_exactly([STARTED, CANCELLED, STARTED])


func test_fingers_that_join_a_second_finger_start_no_drag() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)
	_screen.press(1, CENTRE + Vector2(60.0, 0.0))

	_router.time += QUICK
	_screen.press(2, CENTRE + Vector2(120.0, 0.0))

	assert_array(events).contains_exactly([STARTED, CANCELLED])


# taps


func test_taps_are_off_while_a_draggable_holds_a_drag() -> void:
	var detector: TapDetector = auto_free(TapDetector.new())
	_router.tap_detector = detector
	_add_draggable(1)

	_screen.press(0, CENTRE)
	var during: bool = detector.enabled
	_screen.release(0)

	assert_bool(during).is_false()
	assert_bool(detector.enabled).is_true()


func test_a_two_finger_tap_that_starts_on_a_draggable_is_still_a_tap() -> void:
	var detector: TapFixture = auto_free(TapFixture.new())
	detector.config = _config
	_game.add_child(detector)
	_router.tap_detector = detector
	var taps: Array[int] = []
	detector.tapped.connect(func(finger_count: int) -> void: taps.append(finger_count))
	var events: Array[StringName] = _record(_add_draggable(1))

	_screen.press(0, CENTRE)
	_screen.press(1, CENTRE + Vector2(80.0, 0.0))
	_screen.release(0)
	_screen.release(1)

	assert_array(taps).contains_exactly([2])
	assert_array(events).contains_exactly([STARTED, CANCELLED])


# speed


func test_a_steady_drag_reports_its_speed_on_release() -> void:
	var speeds: Array[Vector2] = _record_speeds(_add_draggable(1))
	_screen.press(0, CENTRE)

	for step: int in range(1, 7):
		_router.time += 0.01
		_screen.drag(0, CENTRE + Vector2(10.0 * step, 0.0))
	_screen.release(0)

	assert_vector(speeds[0]).is_equal_approx(Vector2(1000.0, 0.0), Vector2(TOLERANCE, TOLERANCE))


func test_a_frame_hitch_before_the_lift_gives_no_false_flick() -> void:
	var speeds: Array[Vector2] = _record_speeds(_add_draggable(1))
	_screen.press(0, CENTRE)
	_router.time += 0.01
	_screen.drag(0, CENTRE + Vector2(10.0, 0.0))

	# A long frame: the last moves and the lift arrive together, a microsecond apart.
	_router.time += 0.5
	_screen.drag(0, CENTRE + Vector2(20.0, 0.0))
	_router.time += 0.000001
	_screen.drag(0, CENTRE + Vector2(30.0, 0.0))
	_screen.release(0)

	assert_float(speeds[0].x).is_less(100.0)


func _add_draggable(press_count: int, priority: int = 0) -> Draggable:
	var draggable := Draggable.new()
	draggable.press_count = press_count
	draggable.priority = priority
	_game.add_child(draggable)
	draggable.router = _router
	return draggable


## Returns the list the drag events of [param draggable] are written to, in order.
func _record(draggable: Draggable) -> Array[StringName]:
	var events: Array[StringName] = []
	draggable.drag_started.connect(func(_drag: DragData) -> void: events.append(STARTED))
	draggable.drag_moved.connect(func(_drag: DragData) -> void: events.append(MOVED))
	draggable.drag_ended.connect(func(_drag: DragData) -> void: events.append(ENDED))
	draggable.drag_cancelled.connect(func(_drag: DragData) -> void: events.append(CANCELLED))
	return events


## Returns the list the speeds of [param draggable]'s drags are written to on release.
func _record_speeds(draggable: Draggable) -> Array[Vector2]:
	var speeds: Array[Vector2] = []
	draggable.drag_ended.connect(func(drag: DragData) -> void: speeds.append(drag.velocity))
	return speeds
