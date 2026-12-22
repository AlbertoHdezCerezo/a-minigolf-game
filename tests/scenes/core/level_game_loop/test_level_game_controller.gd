extends GdUnitTestSuite
## LevelGameController, in the real level loop: with the focus, R or a two-finger tap asks for
## a reset and a three-finger tap does not; without the focus it asks for nothing; losing the
## focus cancels a drag of the level. FLOW-03, ARC-14, ARC-17.

const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/level_game_loop.tscn"
)
## Where the fingers of a tap go down.
const TAP_AT: Vector2 = Vector2(40.0, 40.0)
const FINGER_GAP: Vector2 = Vector2(60.0, 0.0)
## Above the shot's and the camera's, so the test's own Draggable takes the drag.
const TOP_PRIORITY: int = 100

var _loop: LevelGameLoop
var _controller: LevelGameController
var _requests: Array[bool] = []


func before_test() -> void:
	_loop = auto_free(LEVEL_GAME_LOOP.instantiate())
	add_child(_loop)
	_controller = _loop.controller
	_requests = []
	_controller.reset_requested.connect(func() -> void: _requests.append(true))
	# The focus, as the GameLoop gives it to the loop being played.
	_controller.enabled = true


func test_r_asks_for_a_reset() -> void:
	_press_reset()

	assert_int(_requests.size()).is_equal(1)


func test_a_two_finger_tap_asks_for_a_reset() -> void:
	_tap(LevelGameController.RESET_FINGERS)

	assert_int(_requests.size()).is_equal(1)


func test_a_three_finger_tap_asks_for_nothing() -> void:
	_tap(3)

	assert_array(_requests).is_empty()


func test_without_the_focus_neither_r_nor_a_two_finger_tap_asks_for_a_reset() -> void:
	_controller.enabled = false

	_press_reset()
	_tap(LevelGameController.RESET_FINGERS)

	assert_array(_requests).is_empty()


func test_losing_the_focus_cancels_a_drag_of_the_level() -> void:
	var draggable := Draggable.new()
	draggable.priority = TOP_PRIORITY
	_loop.add_child(draggable)
	draggable.router = _controller.drag_input_router
	var events: Array[StringName] = []
	draggable.drag_started.connect(func(_drag: DragData) -> void: events.append(&"started"))
	draggable.drag_cancelled.connect(func(_drag: DragData) -> void: events.append(&"cancelled"))
	_touch(0, TAP_AT, true)

	_controller.enabled = false

	assert_array(events).is_equal([&"started", &"cancelled"])


## Presses the key of the reset action, as the keyboard would.
func _press_reset() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	get_viewport().push_input(key)


## A quick tap of `finger_count` fingers, as the touch screen would send it.
func _tap(finger_count: int) -> void:
	for finger: int in finger_count:
		_touch(finger, TAP_AT + FINGER_GAP * finger, true)
	for finger: int in finger_count:
		_touch(finger, TAP_AT + FINGER_GAP * finger, false)


func _touch(finger: int, at: Vector2, is_down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = at
	touch.pressed = is_down
	get_viewport().push_input(touch)
