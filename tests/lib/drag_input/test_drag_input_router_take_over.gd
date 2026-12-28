extends GdUnitTestSuite
## DragInputRouter: one takes over the drag of another with the finger still down, from where it
## went down to where it is, and the other lets go of it. ARC-11, ARC-34, FLOW-08.

const RouterFixture := preload("res://tests/lib/drag_input/test_drag_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const START: Vector2 = Vector2(100.0, 100.0)
const PULLED: Vector2 = Vector2(100.0, 140.0)
const FURTHER: Vector2 = Vector2(100.0, 180.0)

var _first: RouterFixture
var _second: RouterFixture
var _touch: FakeTouchScreen
## What the second router said: the name, where the drag started and where it is.
var _heard: Array[Array] = []
var _cancels: Array[bool] = []


func before_test() -> void:
	_heard = []
	_cancels = []
	_first = _router()
	_second = _router()
	_second.set_process_unhandled_input(false)
	_first.drag_cancelled.connect(func(_drag: DragData) -> void: _cancels.append(true))
	_second.drag_started.connect(_hear.bind("started"))
	_second.drag_moved.connect(_hear.bind("moved"))
	_second.drag_ended.connect(_hear.bind("ended"))
	_touch = FakeTouchScreen.new(get_viewport())


func test_the_drag_goes_on_from_where_the_finger_went_down() -> void:
	_touch.press(0, START)
	_touch.drag(0, PULLED)

	_hand_over()

	assert_array(_heard).is_equal([["started", START, START], ["moved", START, PULLED]])


func test_the_finger_is_followed_until_it_lifts() -> void:
	_touch.press(0, START)
	_touch.drag(0, PULLED)
	_hand_over()

	_touch.drag(0, FURTHER)
	_touch.release(0)

	assert_array(_heard.slice(2)).is_equal([["moved", START, FURTHER], ["ended", START, FURTHER]])


func test_a_finger_that_is_just_lifting_ends_the_drag_there() -> void:
	_first.drag_moved.connect(_hand_over.unbind(1), CONNECT_ONE_SHOT)
	_touch.press(0, START)

	_touch.release_at(0, PULLED)

	assert_array(_heard).is_equal(
		[["started", START, START], ["moved", START, PULLED], ["ended", START, PULLED]]
	)


func test_the_first_router_lets_go_of_the_drag() -> void:
	_touch.press(0, START)
	_touch.drag(0, PULLED)

	_hand_over()

	assert_int(_cancels.size()).is_equal(1)


func test_with_no_finger_down_there_is_nothing_to_take_over() -> void:
	_touch.tap(0, START)

	_hand_over()

	assert_array(_heard).is_empty()


func _router() -> RouterFixture:
	var router: RouterFixture = auto_free(RouterFixture.new())
	router.config = InputConfig.new()
	add_child(router)
	return router


func _hand_over() -> void:
	_second.take_over(_first)
	_first.set_process_unhandled_input(false)
	_second.set_process_unhandled_input(true)


func _hear(drag: DragData, what: String) -> void:
	_heard.append([what, drag.start_position, drag.position])
