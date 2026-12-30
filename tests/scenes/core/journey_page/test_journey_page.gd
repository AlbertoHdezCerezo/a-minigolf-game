extends GdUnitTestSuite
## JourneyPage, in its notebook and under a finger: a new player can only start; with a journey
## under way they go on with it, or begin a new one, which asks first and can be refused; and a
## question left open is gone the next time. FRONT-02, FRONT-03, MODE-02.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/notebook_stack/notebook_stack.tscn")
const FRAME: float = 1.0 / 60.0
## Longer than any change takes.
const SETTLED: float = 6.0

var _stack: NotebookStack
var _page: JourneyPage
var _screen: FakeTouchScreen
var _plays: Array[bool] = []
var _new_journeys: Array[bool] = []


func before_test() -> void:
	_plays = []
	_new_journeys = []
	var router: DragInputRouter = auto_free(DragInputRouter.new())
	router.config = InputConfig.new()
	add_child(router)
	var stage: PaperStage = auto_free(STAGE.instantiate())
	_stack = STACK.instantiate()
	_stack.is_motion_reduced = false
	_stack.picture = auto_free(ColorRect.new())
	add_child(_stack.picture)
	stage.add_child(_stack)
	add_child(stage)
	Draggable.connect_all_in(stage, router)
	# The tests move the time themselves.
	_stack.set_process(false)
	_page = _stack.get_page(NotebookStack.JOURNEY)
	_page.play_pressed.connect(func() -> void: _plays.append(true))
	_page.new_journey_confirmed.connect(func() -> void: _new_journeys.append(true))
	_screen = FakeTouchScreen.new(get_viewport())


func test_a_new_player_can_only_start() -> void:
	_open(false)

	assert_str(_written_on(^"%PlayPrint")).is_equal("menu.journey.start")
	assert_bool(_sticker(^"%New").is_visible_in_tree()).is_false()

	_tap(^"%Play")
	assert_int(_plays.size()).is_equal(1)


func test_with_a_journey_under_way_it_shows_the_level_and_goes_on() -> void:
	_open(true)

	assert_str(_written_on(^"%PlayPrint")).is_equal("menu.journey.continue")
	assert_str(_written_on(^"%NamePrint")).is_equal("Stair at dusk")

	_tap(^"%Play")
	assert_int(_plays.size()).is_equal(1)
	assert_array(_new_journeys).is_empty()


func test_a_new_journey_asks_first() -> void:
	_open(true)

	_tap(^"%New")
	assert_array(_new_journeys).is_empty()
	assert_bool(_sticker(^"%Play").is_visible_in_tree()).is_false()

	_tap(^"%Confirm")
	assert_int(_new_journeys.size()).is_equal(1)
	assert_array(_plays).is_empty()


func test_a_new_journey_refused_leaves_the_page_as_it_was() -> void:
	_open(true)
	_tap(^"%New")

	_tap(^"%Refuse")

	assert_array(_new_journeys).is_empty()
	assert_bool(_sticker(^"%Play").is_visible_in_tree()).is_true()
	assert_bool(_sticker(^"%Confirm").is_visible_in_tree()).is_false()


func test_two_quick_taps_on_a_new_journey_do_not_begin_it() -> void:
	_open(true)

	_tap(^"%New", FRAME)
	_tap(^"%New")

	assert_array(_new_journeys).is_empty()


func test_a_question_left_open_is_gone_the_next_time() -> void:
	_open(true)
	_tap(^"%New")

	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	assert_bool(_sticker(^"%Play").is_visible_in_tree()).is_true()
	assert_bool(_sticker(^"%Confirm").is_visible_in_tree()).is_false()


func test_nothing_on_a_closed_page_can_be_pressed() -> void:
	_page.show_level("Stair at dusk", null, true)

	_tap(^"%Play")

	assert_array(_plays).is_empty()


func _open(is_under_way: bool) -> void:
	_page.show_level("Stair at dusk", null, is_under_way)
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)


func _tap(sticker: NodePath, wait: float = SETTLED) -> void:
	var stage := _stack.get_viewport() as PaperStage
	var camera: Camera3D = stage.get_camera_3d()
	var on_stage: Vector2 = camera.unproject_position(_sticker(sticker).global_position)
	var shrink: Vector2 = get_viewport().get_visible_rect().size / Vector2(stage.size)
	_screen.tap(0, on_stage * shrink)
	_run(wait)


func _sticker(path: NodePath) -> PaperSticker:
	return _page.get_node(path)


func _written_on(path: NodePath) -> String:
	var words: Label = _page.get_node(path).get_node(^"%Word")
	return words.text


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stack._process(FRAME)
