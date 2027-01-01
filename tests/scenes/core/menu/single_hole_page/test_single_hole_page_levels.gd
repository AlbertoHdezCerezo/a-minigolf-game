extends GdUnitTestSuite
## SingleHolePage, for the levels it shows: it says which one it is about once its note is out, but
## for a locked one; the scores and the locks are up to date each time it opens; and only the
## photos near the middle have level pictures, until unloaded. What is printed on it is there for as
## long as it shows. FRONT-04, MODE-03, MODE-04, SAVE-02, ARC-31, ARC-34, ARC-35.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const MadeLevels := preload("res://tests/utils/scripts/made_levels.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/menu/notebook_stack/notebook_stack.tscn")
const FOLDER: String = "user://test_single_hole_page_levels"
const FRAME: float = 1.0 / 60.0
## Longer than any change takes.
const SETTLED: float = 6.0
## Places on the open page, right of the middle of the screen and up from its foot.
const PHOTO: Vector2 = Vector2(125.0, 374.0)
const STICKER: Vector2 = Vector2(-91.0, 284.0)

var _device: PretendDevice
var _stack: NotebookStack
var _page: SingleHolePage
var _note: LevelNote
var _screen: FakeTouchScreen
var _progress: Progress
var _level_picture_library: LevelPictureLibrary
var _played: Array[StringName] = []
var _focused: Array[StringName] = []


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_played = []
	_focused = []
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
	_page = _stack.get_page(NotebookStack.SINGLE_HOLE)
	_note = _page.get_node(^"%LevelNote")
	_page.play_requested.connect(func(level: StringName) -> void: _played.append(level))
	_page.level_focused.connect(func(level: StringName) -> void: _focused.append(level))
	_level_picture_library = LevelPictureLibrary.new(
		create_temp_dir("shipped"), create_temp_dir("saved")
	)
	_progress = Progress.new(FOLDER)
	_progress.level_ended(&"first", LevelResult.new(1, 9.4, true))
	_progress.level_ended(&"first", LevelResult.new(4, 65.9, true))
	_offer(_make_levels())
	_screen = FakeTouchScreen.new(get_viewport())


func after_test() -> void:
	SavedFolder.remove(FOLDER)


func test_it_says_which_level_it_is_about_once_its_note_is_out() -> void:
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	_run(1.0)
	assert_array(_focused).is_empty()
	_run(SETTLED)

	_pull_to_next()
	_run(SETTLED)

	assert_array(_focused).is_equal([&"first", &"second"] as Array[StringName])


func test_it_is_never_about_a_locked_level() -> void:
	_open()
	for level: int in 2:
		_pull_to_next()
		_run(SETTLED)

	assert_str(_written(^"%Name")).is_equal("Third")
	assert_array(_focused).not_contains([&"third"])


func test_closed_right_before_its_note_is_out_it_says_nothing() -> void:
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	var frames: int = 0
	while _focused.is_empty() and frames < roundi(SETTLED / FRAME):
		_run(FRAME)
		frames += 1
	assert_array(_focused).has_size(1)
	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	_stack.show_page(NotebookStack.SINGLE_HOLE)
	_run((frames - 1) * FRAME)
	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	assert_array(_focused).has_size(1)


func test_held_by_a_finger_it_waits_to_say_which_level_it_is_about() -> void:
	_open()
	_screen.press(0, _on(PHOTO))
	_screen.drag(0, _on(PHOTO + Vector2(0.0, 60.0)))
	_screen.drag(0, _on(PHOTO + Vector2(0.0, 148.0)))
	_run(SETTLED)
	assert_str(_written(^"%Name")).is_equal("Second")
	assert_array(_focused).is_equal([&"first"] as Array[StringName])

	# Let go at once it would count as a flick.
	OS.delay_msec(120)
	_screen.release(0)
	_run(SETTLED)

	assert_array(_focused).is_equal([&"first", &"second"] as Array[StringName])


func test_opened_again_on_its_way_out_it_says_again_which_level_it_is_about() -> void:
	_open()
	_stack.show_page(NotebookStack.LANDING)
	_run(0.2)

	_open()

	assert_array(_focused).is_equal([&"first", &"first"] as Array[StringName])


func test_as_long_as_it_shows_what_is_printed_on_it_is_there() -> void:
	for way_out: StringName in [NotebookStack.LANDING, NotebookStack.AWAY]:
		_stack.show_page(NotebookStack.SINGLE_HOLE)
		assert_int(_count_frames_with_a_print_missing()).is_equal(0)
		_stack.show_page(way_out)
		assert_int(_count_frames_with_a_print_missing()).is_equal(0)


func test_back_from_a_level_its_new_result_is_there() -> void:
	_open()
	_pull_to_next()
	_run(SETTLED)
	assert_bool(_is_written(^"%Results")).is_false()
	_stack.show_page(NotebookStack.AWAY)
	_run(SETTLED)

	_progress.level_ended(&"second", LevelResult.new(3, 20.0, true))
	_open()

	assert_str(_written(^"%Name")).is_equal("Second")
	assert_bool(_is_written(^"%Results")).is_true()
	assert_str(_written(^"%Results/Result1/Shots")).is_equal("3 shots")


func test_a_locked_level_can_be_played_once_the_journey_completed_it() -> void:
	var journey := Journey.new(_progress)
	journey.level_ended(CourseLevel.new(&"third", &"third"), LevelResult.new(3, 20.0, true))
	_open()
	for level: int in 2:
		_pull_to_next()
		_run(SETTLED)

	_screen.tap(0, _on(STICKER))

	assert_array(_played).is_equal([&"third"] as Array[StringName])


func test_only_the_photos_near_the_middle_have_a_level_picture() -> void:
	var many: Array[Level] = []
	for index: int in 20:
		many.append(MadeLevels.level(StringName("level_%02d" % index), "Level %02d" % index))
	_offer(many)
	_run(SETTLED)

	assert_object(_level_picture_on(0)).is_not_null()
	assert_object(_level_picture_on(19)).is_null()

	_open()
	for pull: int in 8:
		_pull_to_next()
		_run(1.0)

	assert_object(_level_picture_on(0)).is_null()
	assert_object(_level_picture_on(8)).is_not_null()


func test_the_photos_get_their_level_pictures_one_a_frame_from_the_middle_out() -> void:
	_run(FRAME)
	assert_object(_level_picture_on(0)).is_not_null()
	assert_object(_level_picture_on(1)).is_null()

	_run(FRAME)

	assert_object(_level_picture_on(1)).is_not_null()


func test_its_level_pictures_go_when_unloaded_and_come_back_when_loaded() -> void:
	_run(SETTLED)

	_page.unload_level_pictures()
	_run(SETTLED)
	for photo: int in 3:
		assert_object(_level_picture_on(photo)).is_null()

	_page.load_level_pictures()
	_run(SETTLED)
	for photo: int in 3:
		assert_object(_level_picture_on(photo)).is_not_null()


func test_with_no_levels_the_page_is_bare() -> void:
	var none: Array[Level] = []
	_offer(none)

	_open()

	assert_bool(_page.is_visible_in_tree()).is_false()


## Runs until everything has settled, and counts the frames that show the page without a print.
func _count_frames_with_a_print_missing() -> int:
	var missing: int = 0
	for frame: int in roundi(SETTLED / FRAME):
		_run(FRAME)
		if not _page.is_visible_in_tree():
			continue
		for printed: PaperPrint in _page.find_children("*", "PaperPrint", true, false):
			if printed.size == PaperStage.SMALLEST:
				missing += 1
				break
	return missing


func _open() -> void:
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	_run(SETTLED)


## Slowly, so that it settles on the very next one.
func _pull_to_next() -> void:
	_screen.press(0, _on(PHOTO))
	_screen.drag(0, _on(PHOTO + Vector2(0.0, 60.0)))
	_run(0.2)
	_screen.drag(0, _on(PHOTO + Vector2(0.0, 148.0)))
	_page.step(FRAME)
	OS.delay_msec(120)
	_screen.release(0)


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stack._process(FRAME)


func _on(place: Vector2) -> Vector2:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(size.x / 2.0 + place.x, size.y - place.y)


func _written(path: NodePath) -> String:
	var note_print: Node = _note.get_node(^"%LevelNotePrint")
	return (note_print.get_node(path) as Label).text


func _is_written(path: NodePath) -> bool:
	var written: Control = _note.get_node(^"%LevelNotePrint").get_node(path)
	return written.visible


func _level_picture_on(index: int) -> Texture2D:
	var photos: Node = _page.get_node(^"%PhotoStrip").get_node(^"%Photos")
	return (photos.get_child(index).get_node(^"%Photo") as PaperSheet).picture


func _make_levels() -> Array[Level]:
	return [
		MadeLevels.level(&"first", "First"),
		MadeLevels.level(&"second", "Second"),
		MadeLevels.level(&"third", "Third", true),
	]


## Gives the page [param levels], in this order.
func _offer(levels: Array[Level]) -> void:
	var ids: Array[StringName] = []
	for level: Level in levels:
		ids.append(level.id)
	# Apart from the ones a test offered before.
	var folder: String = FOLDER.path_join("made_%d" % levels.size())
	var library: LevelLibrary = MadeLevels.library_of(levels, folder)
	_page.set_up(SingleHole.new(_progress, ids, library), _level_picture_library)
