extends GdUnitTestSuite
## InputRouter with several fingers, driven with simulated touches: a second finger cancels a
## drag and makes a tap; losing focus, pausing, the system taking the touch, a lost lift or a
## Draggable that stops listening cancels.
## SHOT-01, SCN-04, FLOW-03, PLAT-01, ARC-11.

const Fixture := preload("res://tests/utils/nodes/test_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
## Comfortably inside the double-press time, the tap time and the velocity window.
const QUICK: float = 0.05
const CENTRE: Vector2 = Vector2(200.0, 400.0)
const STARTED: StringName = &"started"
const MOVED: StringName = &"moved"
const ENDED: StringName = &"ended"
const CANCELLED: StringName = &"cancelled"

var _screen: FakeTouchScreen
var _router: Fixture
var _config: InputConfig
var _game: Node
var _screen_width: float


func before_test() -> void:
	_config = InputConfig.new()
	_game = auto_free(Node.new())
	_router = Fixture.new()
	_router.config = _config
	_game.add_child(_router)
	add_child(_game)
	_screen = FakeTouchScreen.new(_router.get_viewport())
	_screen_width = _router.get_viewport().get_visible_rect().size.x


# fingers and taps


func test_a_second_finger_cancels_the_drag() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)

	_screen.press(1, CENTRE + Vector2(80.0, 0.0))
	_screen.drag(0, CENTRE + Vector2(30.0, 0.0))
	_screen.release(0)

	assert_array(events).contains_exactly([STARTED, CANCELLED])


func test_a_quick_two_finger_tap_is_reported() -> void:
	var taps: Array[int] = _record_taps()

	_screen.press(0, CENTRE)
	_screen.press(1, CENTRE + Vector2(80.0, 0.0))
	_router.time += QUICK
	_screen.release(0)
	_screen.release(1)

	assert_array(taps).contains_exactly([2])


func test_a_quick_three_finger_tap_is_reported() -> void:
	var taps: Array[int] = _record_taps()

	for finger: int in 3:
		_screen.press(finger, CENTRE + Vector2(60.0 * finger, 0.0))
	_router.time += QUICK
	for finger: int in 3:
		_screen.release(finger)

	assert_array(taps).contains_exactly([3])


func test_fingers_lifted_after_the_tap_time_make_no_tap() -> void:
	var taps: Array[int] = _record_taps()

	_screen.press(0, CENTRE)
	_screen.press(1, CENTRE + Vector2(80.0, 0.0))
	_router.time += _config.tap_time + QUICK
	_screen.release(0)
	_screen.release(1)

	assert_array(taps).is_empty()


func test_fingers_that_move_make_no_tap() -> void:
	var taps: Array[int] = _record_taps()
	var moved: Vector2 = CENTRE + Vector2(_config.tap_distance * _screen_width + 10.0, 0.0)

	_screen.press(0, CENTRE)
	_screen.press(1, CENTRE + Vector2(80.0, 0.0))
	_screen.drag(0, moved)
	_screen.release(0)
	_screen.release(1)

	assert_array(taps).is_empty()


func test_a_single_finger_tap_is_not_reported_as_a_tap() -> void:
	var taps: Array[int] = _record_taps()

	_screen.tap(0, CENTRE)

	assert_array(taps).is_empty()


# cancel


func test_losing_focus_cancels_the_drag() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)

	_router.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_screen.release(0)

	assert_array(events).contains_exactly([STARTED, CANCELLED])


func test_going_to_the_background_cancels_the_drag() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)

	_router.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_screen.release(0)

	assert_array(events).contains_exactly([STARTED, CANCELLED])


func test_a_touch_cancelled_by_the_system_cancels_the_drag() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)

	_screen.cancel(0)

	assert_array(events).contains_exactly([STARTED, CANCELLED])


func test_a_finger_pressed_again_without_its_lift_starts_afresh() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)

	_screen.press(0, CENTRE + Vector2(100.0, 0.0))
	_screen.release(0)

	assert_array(events).contains_exactly([STARTED, CANCELLED, STARTED, ENDED])


func test_a_lost_lift_of_another_finger_does_not_block_later_drags() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))
	_screen.press(0, CENTRE)
	_screen.press(1, CENTRE + Vector2(80.0, 0.0))
	_screen.release(0)

	_router.time += _config.tap_time + QUICK
	_screen.press(0, CENTRE)

	assert_array(events).contains_exactly([STARTED, CANCELLED, STARTED])


func test_a_draggable_disabled_mid_drag_is_cancelled_and_hears_no_more() -> void:
	var draggable: Draggable = _add_draggable(1)
	var events: Array[StringName] = _record(draggable)
	_screen.press(0, CENTRE)

	draggable.enabled = false
	_screen.drag(0, CENTRE + Vector2(30.0, 0.0))
	_screen.release(0)

	assert_array(events).contains_exactly([STARTED, CANCELLED])


func test_a_draggable_taken_out_of_the_tree_mid_drag_is_cancelled() -> void:
	var draggable: Draggable = _add_draggable(1)
	var events: Array[StringName] = _record(draggable)
	_screen.press(0, CENTRE)

	_game.remove_child(draggable)
	_screen.drag(0, CENTRE + Vector2(30.0, 0.0))
	draggable.free()

	assert_array(events).contains_exactly([STARTED, CANCELLED])


func _add_draggable(press_count: int, priority: int = 0) -> Draggable:
	var draggable := Draggable.new()
	draggable.press_count = press_count
	draggable.priority = priority
	_game.add_child(draggable)
	return draggable


## Returns the list the drag events of [param draggable] are written to, in order.
func _record(draggable: Draggable) -> Array[StringName]:
	var events: Array[StringName] = []
	draggable.drag_started.connect(func(_drag: DragData) -> void: events.append(STARTED))
	draggable.drag_moved.connect(func(_drag: DragData) -> void: events.append(MOVED))
	draggable.drag_ended.connect(func(_drag: DragData) -> void: events.append(ENDED))
	draggable.drag_cancelled.connect(func(_drag: DragData) -> void: events.append(CANCELLED))
	return events


## Returns the list the finger counts of the router's taps are written to.
func _record_taps() -> Array[int]:
	var taps: Array[int] = []
	_router.tapped.connect(func(finger_count: int) -> void: taps.append(finger_count))
	return taps
