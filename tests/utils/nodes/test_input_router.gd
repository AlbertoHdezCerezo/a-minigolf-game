extends GdUnitTestSuite
## InputRouter with one finger, driven with simulated touches: a press and a double press reach
## the Draggable that answers to them, a drag reports its moves, UI controls take
## their touches first, and the mouse arrives as touch.
## SHOT-01, SCN-04, FLOW-03, PLAT-01, ARC-11.

const Fixture := preload("res://tests/utils/nodes/test_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const TOLERANCE: float = 0.001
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


# press and double press


func test_a_press_reaches_a_draggable_that_answers_to_a_press() -> void:
	var events: Array[StringName] = _record(_add_draggable(1))

	_screen.press(0, CENTRE)

	assert_array(events).contains_exactly([STARTED])


func test_two_quick_close_presses_make_a_double_press() -> void:
	var single: Array[StringName] = _record(_add_draggable(1))
	var double: Array[StringName] = _record(_add_draggable(2))
	_screen.tap(0, CENTRE)
	_router.time += QUICK

	_screen.press(0, CENTRE + Vector2(5.0, 5.0))

	assert_array(double).contains_exactly([STARTED])
	assert_array(single).contains_exactly([STARTED, ENDED])


func test_a_second_press_after_the_double_press_time_is_a_single_press() -> void:
	var double: Array[StringName] = _record(_add_draggable(2))
	_screen.tap(0, CENTRE)
	_router.time += _config.double_press_time + QUICK

	_screen.press(0, CENTRE)

	assert_array(double).is_empty()


func test_a_second_press_far_from_the_first_is_a_single_press() -> void:
	var double: Array[StringName] = _record(_add_draggable(2))
	_screen.tap(0, CENTRE)
	_router.time += QUICK

	_screen.press(0, CENTRE + Vector2(_config.double_press_distance * _screen_width + 10.0, 0.0))

	assert_array(double).is_empty()


# who gets a drag


func test_only_the_draggable_that_took_the_drag_hears_it_move_and_end() -> void:
	var taker: Array[StringName] = _record(_add_draggable(1))
	var other: Array[StringName] = _record(_add_draggable(2))

	_screen.press(0, CENTRE)
	_screen.drag(0, CENTRE + Vector2(30.0, 0.0))
	_screen.release(0)

	assert_array(taker).contains_exactly([STARTED, MOVED, ENDED])
	assert_array(other).is_empty()


func test_a_disabled_draggable_is_never_offered_a_drag() -> void:
	var draggable: Draggable = _add_draggable(1)
	draggable.enabled = false
	var events: Array[StringName] = _record(draggable)

	_screen.press(0, CENTRE)

	assert_array(events).is_empty()


func test_the_highest_priority_takes_the_drag() -> void:
	var low: Array[StringName] = _record(_add_draggable(1, 0))
	var high: Array[StringName] = _record(_add_draggable(1, 5))

	_screen.press(0, CENTRE)

	assert_array(high).contains_exactly([STARTED])
	assert_array(low).is_empty()


func test_a_drag_reports_where_it_started_and_how_far_it_moved() -> void:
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


# project settings


func test_the_mouse_arrives_as_touch_and_touch_never_as_a_mouse() -> void:
	var touch_from_mouse: bool = ProjectSettings.get_setting(
		"input_devices/pointing/emulate_touch_from_mouse"
	)
	var mouse_from_touch: bool = ProjectSettings.get_setting(
		"input_devices/pointing/emulate_mouse_from_touch"
	)

	assert_bool(touch_from_mouse).is_true()
	assert_bool(mouse_from_touch).is_false()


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
