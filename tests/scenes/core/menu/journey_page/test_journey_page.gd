extends GdUnitTestSuite
## JourneyPage, in its notebook and under a finger: a new player can only start; with a journey
## under way they go on with it, or begin a new one, which asks first and can be refused; and a
## question left open is gone the next time. FRONT-02, FRONT-03, MODE-02.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/menu/notebook_stack/notebook_stack.tscn")
const FOLDER: String = "user://test_journey_page"
const FRAME: float = 1.0 / 60.0
## Longer than any change takes.
const SETTLED: float = 6.0

var _device: PretendDevice
var _stack: NotebookStack
var _page: JourneyPage
var _level_picture_library: LevelPictureLibrary
var _screen: FakeTouchScreen
var _plays: Array[bool] = []
var _resets: Array[bool] = []


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_plays = []
	_resets = []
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
	_level_picture_library = auto_free(LevelPictureLibrary.new())
	_level_picture_library.store = LevelPictureStore.new(
		create_temp_dir("shipped"), create_temp_dir("saved")
	)
	add_child(_level_picture_library)
	_page = _stack.get_page(NotebookStack.JOURNEY)
	_page.play_pressed.connect(func() -> void: _plays.append(true))
	_page.journey_reset_confirmed.connect(func() -> void: _resets.append(true))
	_screen = FakeTouchScreen.new(get_viewport())


func after_test() -> void:
	SavedFolder.remove(FOLDER)


func test_a_new_player_can_only_start() -> void:
	_open(false)

	assert_str(_written_on_play()).is_equal("menu.journey.start")
	assert_bool(_sticker(^"%New").is_visible_in_tree()).is_false()

	_tap(^"%Play")
	assert_int(_plays.size()).is_equal(1)


func test_with_a_journey_under_way_it_shows_the_level_and_goes_on() -> void:
	_open(true)

	assert_str(_written_on_play()).is_equal("menu.journey.continue")
	assert_str(_written_on(^"%NamePrint")).is_equal("Stair at dusk")

	_tap(^"%Play")
	assert_int(_plays.size()).is_equal(1)
	assert_array(_resets).is_empty()


func test_a_new_journey_asks_first() -> void:
	_open(true)

	_tap(^"%New")
	assert_array(_resets).is_empty()
	assert_bool(_sticker(^"%Play").is_visible_in_tree()).is_false()

	_tap(^"%ConfirmJourneyReset")
	assert_int(_resets.size()).is_equal(1)
	assert_array(_plays).is_empty()


func test_a_new_journey_refused_leaves_the_page_as_it_was() -> void:
	_open(true)
	_tap(^"%New")

	_tap(^"%CancelJourneyReset")

	assert_array(_resets).is_empty()
	assert_bool(_sticker(^"%Play").is_visible_in_tree()).is_true()
	assert_bool(_sticker(^"%ConfirmJourneyReset").is_visible_in_tree()).is_false()


func test_two_quick_taps_on_a_new_journey_do_not_begin_it() -> void:
	_open(true)

	_tap(^"%New", FRAME)
	_tap(^"%New")

	assert_array(_resets).is_empty()


func test_a_question_left_open_is_gone_the_next_time() -> void:
	_open(true)
	_tap(^"%New")

	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	assert_bool(_sticker(^"%Play").is_visible_in_tree()).is_true()
	assert_bool(_sticker(^"%ConfirmJourneyReset").is_visible_in_tree()).is_false()


func test_it_shows_where_the_journey_stands_each_time_it_opens() -> void:
	var journey: Journey = _a_journey(false)
	_page.set_up(journey, _level_picture_library)
	assert_str(_written_on(^"%NamePrint")).is_equal("Tower Stair")

	_complete_the_first_level_of(journey)
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	assert_str(_written_on(^"%NamePrint")).is_equal("Stair at dusk")
	assert_str(_written_on_play()).is_equal("menu.journey.continue")
	assert_bool(_sticker(^"%New").is_visible_in_tree()).is_true()


func test_its_level_picture_goes_when_unloaded_and_comes_back_when_loaded() -> void:
	var photo: PaperSheet = _page.get_node(^"%Photo")
	_page.set_up(_a_journey(false), _level_picture_library)
	assert_object(photo.picture).is_not_null()

	_page.unload_level_picture()
	assert_object(photo.picture).is_null()

	_page.load_level_picture()
	assert_object(photo.picture).is_not_null()


func test_nothing_on_a_closed_page_can_be_pressed() -> void:
	_page.set_up(_a_journey(true), _level_picture_library)

	_tap(^"%Play")

	assert_array(_plays).is_empty()


func _open(is_under_way: bool) -> void:
	_page.set_up(_a_journey(is_under_way), _level_picture_library)
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)


## With one under way, it stands at the second level.
func _a_journey(is_under_way: bool) -> Journey:
	var journey := Journey.new(Progress.new(FOLDER))
	if is_under_way:
		_complete_the_first_level_of(journey)
	return journey


func _complete_the_first_level_of(journey: Journey) -> void:
	var course: Course = Course.store.load_from(Journey.COURSE).value
	journey.level_ended(course.first(), LevelResult.new(3, 20.0, true))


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


func _written_on_play() -> String:
	return (_page.get_node(^"%Play") as LabelSticker).word
