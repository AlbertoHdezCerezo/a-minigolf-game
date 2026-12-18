extends GdUnitTestSuite
## InputRouter's drag speed, driven with simulated touches on a clock the test sets: a steady
## drag reports its speed on release, a finger held still has none, and a frame hitch makes no
## false flick. SCN-04, ARC-11.

const Fixture := preload("res://tests/utils/nodes/test_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const TOLERANCE: float = 0.001
## Comfortably inside the velocity window.
const QUICK: float = 0.05
const CENTRE: Vector2 = Vector2(200.0, 400.0)

var _router: Fixture
var _config: InputConfig
var _game: Node
var _screen: FakeTouchScreen


func before_test() -> void:
	_config = InputConfig.new()
	_game = auto_free(Node.new())
	_router = Fixture.new()
	_router.config = _config
	_game.add_child(_router)
	add_child(_game)
	_screen = FakeTouchScreen.new(_router.get_viewport())


func test_a_steady_drag_reports_its_speed_on_release() -> void:
	var draggable: Draggable = _add_draggable(1)
	var speeds: Array[Vector2] = []
	draggable.drag_ended.connect(func(drag: DragData) -> void: speeds.append(drag.velocity))
	_screen.press(0, CENTRE)

	for step: int in range(1, 6):
		_router.time += 0.01
		_screen.drag(0, CENTRE + Vector2(10.0 * step, 0.0))
	_router.time += 0.01
	_screen.drag(0, CENTRE + Vector2(60.0, 0.0))
	_screen.release(0)

	assert_vector(speeds[0]).is_equal_approx(Vector2(1000.0, 0.0), Vector2(TOLERANCE, TOLERANCE))


func test_a_finger_held_still_before_lifting_has_no_speed() -> void:
	var draggable: Draggable = _add_draggable(1)
	var speeds: Array[Vector2] = []
	draggable.drag_ended.connect(func(drag: DragData) -> void: speeds.append(drag.velocity))
	_screen.press(0, CENTRE)
	_router.time += 0.01
	_screen.drag(0, CENTRE + Vector2(50.0, 0.0))

	_router.time += _config.velocity_window + QUICK
	_screen.release(0)

	assert_vector(speeds[0]).is_equal(Vector2.ZERO)


func test_a_frame_hitch_before_the_lift_gives_no_false_flick() -> void:
	var draggable: Draggable = _add_draggable(1)
	var speeds: Array[Vector2] = []
	draggable.drag_ended.connect(func(drag: DragData) -> void: speeds.append(drag.velocity))
	_screen.press(0, CENTRE)
	_router.time += 0.01
	_screen.drag(0, CENTRE + Vector2(10.0, 0.0))

	# A long frame: the last move and the lift arrive together, a microsecond apart.
	_router.time += 0.5
	_screen.drag(0, CENTRE + Vector2(20.0, 0.0))
	_router.time += 0.000001
	_screen.drag(0, CENTRE + Vector2(30.0, 0.0))
	_screen.release(0)

	assert_float(speeds[0].x).is_less(100.0)


func _add_draggable(press_count: int) -> Draggable:
	var draggable := Draggable.new()
	draggable.press_count = press_count
	_game.add_child(draggable)
	return draggable
