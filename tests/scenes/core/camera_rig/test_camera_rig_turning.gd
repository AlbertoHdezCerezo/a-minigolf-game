extends GdUnitTestSuite
## CameraRig turned through the input layer: a double press and drag anywhere turns the view,
## a single drag never does, and on release or a cancel the view settles on a 90° view, one
## further after a flick. SCN-04, ARC-06, ARC-11.

const RouterFixture := preload("res://tests/utils/nodes/test_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const RIG_SCENE: PackedScene = preload("res://scenes/core/camera_rig/camera_rig.tscn")
const TOLERANCE: float = 0.0001
const SCREEN: Vector2i = Vector2i(402, 874)
const FIRST_REST: float = PI / 4.0
const START: Vector2 = Vector2(150.0, 500.0)
## Comfortably inside the double-press time.
const QUICK: float = 0.05

var _router: RouterFixture
var _touch: FakeTouchScreen
var _pivot: CameraPivot
var _config: CameraConfig


func before_test() -> void:
	_config = CameraConfig.new()
	_config.settle_time = 0.0
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = SCREEN
	add_child(screen)
	var rig: CameraRig = auto_free(RIG_SCENE.instantiate())
	rig.config = _config
	screen.add_child(rig)
	_pivot = rig.get_node(^"%CameraPivot")
	_router = auto_free(RouterFixture.new())
	_router.config = InputConfig.new()
	screen.add_child(_router)
	_touch = FakeTouchScreen.new(screen)


func test_a_double_press_and_drag_turns_the_view_with_the_finger() -> void:
	_double_press()

	_touch.drag(0, START + Vector2(_pixels_for(30.0), 0.0))

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - deg_to_rad(30.0), TOLERANCE)


func test_a_single_drag_never_turns_the_view() -> void:
	_touch.press(0, START)

	_touch.drag(0, START + Vector2(_pixels_for(30.0), 0.0))

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST, TOLERANCE)


func test_a_turn_released_past_halfway_settles_on_the_next_view() -> void:
	_double_press()
	_touch.drag(0, START + Vector2(_pixels_for(50.0), 0.0))

	_router.time += 1.0
	_touch.release(0)

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - PI / 2.0, TOLERANCE)


func test_a_quick_flick_carries_the_view_on_to_the_next_one_only() -> void:
	_double_press()

	for step: int in range(1, 4):
		_router.time += 0.01
		_touch.drag(0, START + Vector2(_pixels_for(10.0) * step, 0.0))
	_touch.release(0)

	# 30° turned at 1000°/s: past halfway once carried on, and far past the view after.
	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - PI / 2.0, TOLERANCE)


func test_a_cancelled_turn_settles_on_the_nearest_view() -> void:
	_double_press()
	_touch.drag(0, START + Vector2(_pixels_for(60.0), 0.0))

	_router.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - PI / 2.0, TOLERANCE)


## Presses, lets go and presses again at START, quickly enough to make a double press.
func _double_press() -> void:
	_touch.tap(0, START)
	_router.time += QUICK
	_touch.press(0, START)


func _pixels_for(degrees: float) -> float:
	return degrees / _config.turn_degrees_per_screen_width * SCREEN.x
