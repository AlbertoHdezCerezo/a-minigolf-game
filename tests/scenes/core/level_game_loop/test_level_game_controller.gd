extends GdUnitTestSuite
## LevelGameController, in the real level loop: with the focus, R or a two-finger tap asks for
## a reset and a three-finger tap does not; without the focus it asks for nothing; losing the
## focus cancels a drag of the level. A pinch zooms the level's view and shows on the HUD,
## only with the focus; a two-finger tap zooms nothing; and neither a pinch that starts as a
## pull-back nor a pinch finger put down again shoots. FLOW-03, SHOT-01, SCN-08, HUD-02,
## ARC-14, ARC-17.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")

const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/level_game_loop.tscn"
)
## Where the fingers of a tap go down.
const TAP_AT: Vector2 = Vector2(40.0, 40.0)
const FINGER_GAP: Vector2 = Vector2(60.0, 0.0)
## Above the shot's and the camera's, so the test's own Draggable takes the drag.
const TOP_PRIORITY: int = 100
## Where the two fingers of a pinch go down, and how far each moves apart.
const PINCH_LEFT: Vector2 = Vector2(150.0, 400.0)
const PINCH_RIGHT: Vector2 = Vector2(250.0, 400.0)
const SPREAD: Vector2 = Vector2(60.0, 0.0)
## A pull-back long enough to arm a shot.
const PULL: Vector2 = Vector2(0.0, 300.0)
## Physics steps enough for a released shot to be fired.
const DIVE_STEPS: int = 60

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
	_loop.start()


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


func test_a_pinch_zooms_the_view_and_the_hud_shows_it() -> void:
	var size: float = _camera().size

	_pinch(FakeTouchScreen.new(get_viewport()))
	await get_tree().process_frame
	await get_tree().process_frame

	var zoom: RollingText = _loop.get_node("%LevelGameHud").get_node("%Zoom")
	assert_float(_camera().size).is_less(size)
	assert_str(zoom.text).is_not_equal("100%")


func test_without_the_focus_a_pinch_zooms_nothing() -> void:
	var size: float = _camera().size
	_controller.enabled = false

	_pinch(FakeTouchScreen.new(get_viewport()))
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(_camera().size).is_equal(size)


func test_a_two_finger_tap_zooms_nothing() -> void:
	var size: float = _camera().size

	_tap(LevelGameController.RESET_FINGERS)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(_camera().size).is_equal(size)


func test_a_pinch_that_starts_as_a_pull_back_shoots_nothing() -> void:
	var level: Level = _loop.get_node("%Level")
	var shots: Array[bool] = []
	level.ball.shot_taken.connect(func(_velocity: Vector3) -> void: shots.append(true))
	_loop.start()
	await get_tree().physics_frame
	var screen := FakeTouchScreen.new(get_viewport())
	screen.press(0, PINCH_LEFT)
	screen.drag(0, PINCH_LEFT + PULL)

	screen.press(1, PINCH_RIGHT)
	screen.drag(1, PINCH_RIGHT + SPREAD)
	screen.release(1)
	screen.drag(0, PINCH_LEFT + PULL * 1.2)
	screen.release(0)
	for _step: int in DIVE_STEPS:
		await get_tree().physics_frame

	assert_array(shots).is_empty()


func test_a_pinch_finger_put_down_again_aims_no_shot() -> void:
	var level: Level = _loop.get_node("%Level")
	var shots: Array[bool] = []
	level.ball.shot_taken.connect(func(_velocity: Vector3) -> void: shots.append(true))
	_loop.start()
	await get_tree().physics_frame
	var screen := FakeTouchScreen.new(get_viewport())
	screen.press(0, PINCH_LEFT)
	screen.press(1, PINCH_RIGHT)
	screen.drag(1, PINCH_RIGHT + SPREAD)
	screen.release(1)
	# Past the time in which a press still belongs to the tap of the second finger.
	await get_tree().create_timer(InputConfig.new().tap_time * 1.5).timeout

	screen.press(1, PINCH_RIGHT)
	screen.drag(1, PINCH_RIGHT + PULL)
	screen.release(1)
	screen.release(0)
	for _step: int in DIVE_STEPS:
		await get_tree().physics_frame

	assert_array(shots).is_empty()


func _camera() -> Camera3D:
	return get_viewport().get_camera_3d()


## Puts two fingers down and moves them apart, far enough to zoom in.
func _pinch(screen: FakeTouchScreen) -> void:
	screen.press(0, PINCH_LEFT)
	screen.press(1, PINCH_RIGHT)
	screen.drag(0, PINCH_LEFT - SPREAD)
	screen.drag(1, PINCH_RIGHT + SPREAD)
	screen.drag(1, PINCH_RIGHT + SPREAD * 1.5)
	screen.release(0)
	screen.release(1)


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
