extends GdUnitTestSuite
## NotebookStack under a finger: a tap or a pull opens and closes a notebook, it leans while it is
## held, and one on its way does not jump to the finger. FRONT-01, FRONT-02, ARC-11.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/menu/notebook_stack/notebook_stack.tscn")
const FRAME: float = 1.0 / 60.0
## Longer than any change takes.
const SETTLED: float = 6.0
const TOLERANCE: float = 0.01
const IN_ORDER: Array[StringName] = [
	NotebookStack.JOURNEY, NotebookStack.SINGLE_HOLE, NotebookStack.SETTINGS
]

var _device: PretendDevice
var _stack: NotebookStack
var _journey: PaperNotebook
var _single_hole: PaperNotebook
var _screen: FakeTouchScreen


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	var router: DragInputRouter = auto_free(DragInputRouter.new())
	router.config = InputConfig.new()
	add_child(router)
	var stage: PaperStage = auto_free(STAGE.instantiate())
	_stack = STACK.instantiate()
	_stack.picture = auto_free(ColorRect.new())
	add_child(_stack.picture)
	stage.add_child(_stack)
	add_child(stage)
	Draggable.connect_all_in(stage, router)
	# The tests move the time themselves.
	_stack.set_process(false)
	_journey = _stack.get_notebook(NotebookStack.JOURNEY)
	_single_hole = _stack.get_notebook(NotebookStack.SINGLE_HOLE)
	_screen = FakeTouchScreen.new(get_viewport())


func test_a_tap_on_a_notebook_opens_it() -> void:
	_screen.tap(0, _on(690.0))

	assert_str(_stack.page).is_equal(NotebookStack.JOURNEY)


func test_a_tap_where_both_are_goes_to_the_one_on_top() -> void:
	_screen.tap(0, _on(775.0))

	assert_str(_stack.page).is_equal(NotebookStack.SINGLE_HOLE)


func test_pulled_up_a_notebook_follows_the_finger_and_opens() -> void:
	_screen.press(0, _on(690.0))
	_screen.drag(0, _on(630.0))
	var pulled: float = _journey.height.value
	_screen.release(0)

	assert_float(pulled).is_equal_approx(_closed(NotebookStack.JOURNEY) - 60.0, 0.5)
	assert_str(_stack.page).is_equal(NotebookStack.JOURNEY)


func test_pulled_down_an_open_notebook_closes() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	_screen.press(0, _on(300.0))
	_screen.drag(0, _on(420.0))
	_screen.release(0)

	assert_str(_stack.page).is_equal(NotebookStack.LANDING)


func test_a_tap_on_an_open_page_leaves_it_open() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	_screen.tap(0, _on(300.0))

	assert_str(_stack.page).is_equal(NotebookStack.JOURNEY)


func test_a_tap_on_the_top_closes_a_notebook_that_has_a_head() -> void:
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	_run(SETTLED)

	_screen.tap(0, _on(_open(NotebookStack.SINGLE_HOLE) + 60.0))

	assert_str(_stack.page).is_equal(NotebookStack.LANDING)


func test_a_pull_that_is_cancelled_puts_the_notebook_back() -> void:
	_screen.press(0, _on(690.0))
	_screen.drag(0, _on(630.0))
	_screen.cancel(0)
	_run(SETTLED)

	assert_str(_stack.page).is_equal(NotebookStack.LANDING)
	assert_float(_journey.height.value).is_equal(_closed(NotebookStack.JOURNEY))


func test_a_notebook_leans_while_a_finger_is_on_it() -> void:
	_screen.press(0, _on(690.0) + Vector2(120.0, 0.0))
	_run(1.0)
	var leaning: float = _journey.rotation.y
	_screen.cancel(0)
	_run(SETTLED)

	assert_float(leaning).is_less(-0.02)
	assert_float(_journey.rotation.y).is_equal_approx(0.0, 0.001)


func test_only_the_notebook_under_the_mouse_leans() -> void:
	_stack.hover(_on(775.0) + Vector2(120.0, 0.0))
	_run(1.0)

	assert_float(_single_hole.rotation.y).is_less(-0.02)
	assert_float(_journey.rotation.y).is_equal_approx(0.0, 0.001)


func test_a_notebook_stands_back_as_the_mouse_leaves() -> void:
	_stack.hover(_on(690.0) + Vector2(120.0, 0.0))
	_run(1.0)
	_stack.hover(Vector2.INF)
	_run(SETTLED)

	assert_float(_journey.rotation.y).is_equal_approx(0.0, 0.001)


func test_the_mouse_lets_down_the_corner_of_a_sticker_on_the_open_page() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)
	var close: PaperSticker = _stack.get_page(NotebookStack.JOURNEY).close_sticker

	_stack.hover(_where_shows(close))
	for frame: int in 60:
		close._process(FRAME)
	var hovered: float = close.get_peel()
	_stack.hover(Vector2.INF)
	for frame: int in 120:
		close._process(FRAME)

	assert_float(hovered).is_between(0.2, 0.8)
	assert_float(close.get_peel()).is_equal_approx(1.0, 0.001)


func test_a_notebook_closed_under_the_mouse_stands_back() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)
	_stack.hover(_on(300.0) + Vector2(120.0, 0.0))
	_run(1.0)

	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	assert_float(_journey.rotation.y).is_equal_approx(0.0, 0.001)


func test_pulled_down_on_its_way_up_a_notebook_turns_back_without_a_jump() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(0.9)
	var height: float = _journey.height.value

	_screen.press(0, _on(700.0))
	_screen.drag(0, _on(800.0))
	var pulled: float = _journey.height.value
	_screen.release(0)

	assert_float(pulled).is_equal_approx(height, TOLERANCE)
	assert_str(_stack.page).is_equal(NotebookStack.LANDING)


func test_a_page_asked_for_while_a_finger_holds_a_notebook_stays() -> void:
	_screen.press(0, _on(690.0))
	_screen.drag(0, _on(630.0))

	_stack.show_page(NotebookStack.AWAY)
	_screen.cancel(0)
	_run(SETTLED)

	assert_float(_journey.height.value).is_greater(_stack.config.designed_height)


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stack._process(FRAME)


## The middle of the screen, [param down] design pixels from its top as it was designed.
func _on(down: float) -> Vector2:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(screen.x / 2.0, screen.y - _stack.config.designed_height + down)


func _closed(notebook: StringName) -> float:
	return _stack.config.get_closed_height(IN_ORDER.find(notebook), IN_ORDER.size())


func _open(notebook: StringName) -> float:
	return _stack.config.get_open_height(IN_ORDER.find(notebook))


## Where the middle of [param piece] shows on the screen.
func _where_shows(piece: Node3D) -> Vector2:
	var eye: Vector3 = piece.get_viewport().get_camera_3d().global_position
	var way: Vector3 = piece.global_position - eye
	var at: Vector3 = eye - way * (eye.z / way.z)
	return get_viewport().get_visible_rect().size / 2.0 + Vector2(at.x, -at.y)
