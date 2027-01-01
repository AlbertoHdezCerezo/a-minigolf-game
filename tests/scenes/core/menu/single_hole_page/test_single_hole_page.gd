extends GdUnitTestSuite
## SingleHolePage: once the strip of photos is in its place the note of the level in the middle
## comes out; a flick puts it away and brings another; the note's sticker and a tap on the photo in
## the middle play that level; one that is locked cannot be played. FRONT-04, MODE-03, MODE-04.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const MadeLevels := preload("res://tests/utils/scripts/made_levels.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/menu/notebook_stack/notebook_stack.tscn")
const FOLDER: String = "user://test_single_hole_page"
const FRAME: float = 1.0 / 60.0
## Longer than any change takes.
const SETTLED: float = 6.0
## More frames than a fade ever takes.
const FRAMES_TO_FADE: int = 2000
## Places on the open page, right of the middle of the screen and up from its foot.
const PHOTO: Vector2 = Vector2(125.0, 374.0)
const NEXT_PHOTO: Vector2 = Vector2(107.0, 227.0)
const STICKER: Vector2 = Vector2(-91.0, 284.0)
const BARE_PAGE: Vector2 = Vector2(-100.0, 210.0)
## The strip, and the roll its paper is bent over.
const STRIP_HALF_LENGTH: float = 750.0
const STRIP_RADIUS: float = 1412.0

var _device: PretendDevice
var _stack: NotebookStack
var _page: SingleHolePage
var _note: LevelNote
var _screen: FakeTouchScreen
var _progress: Progress
var _level_picture_library: LevelPictureLibrary
var _played: Array[StringName] = []


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_played = []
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
	_level_picture_library = auto_free(LevelPictureLibrary.new())
	_level_picture_library.store = LevelPictureStore.new(
		create_temp_dir("shipped"), create_temp_dir("saved")
	)
	add_child(_level_picture_library)
	_progress = Progress.new(FOLDER)
	_progress.level_ended(&"first", LevelResult.new(1, 9.4, true, 1250))
	_progress.level_ended(&"first", LevelResult.new(4, 65.9, true))
	_offer(_make_levels())
	_screen = FakeTouchScreen.new(get_viewport())


func after_test() -> void:
	SavedFolder.remove(FOLDER)


func test_the_strip_waits_out_of_sight_until_its_notebook_opens() -> void:
	assert_bool(_page.is_visible_in_tree()).is_false()

	_open()

	assert_bool(_page.is_visible_in_tree()).is_true()


func test_the_strip_comes_up_from_below_and_goes_back_down() -> void:
	_open()
	var in_place: Vector3 = _page.global_position

	_stack.show_page(NotebookStack.LANDING)
	_run(0.3)
	assert_float(_page.global_position.y).is_less(in_place.y - 100.0)

	_run(SETTLED)
	_open()
	assert_vector(_page.global_position).is_equal_approx(in_place, Vector3.ONE)


func test_the_strip_is_all_under_the_screen_when_it_first_shows_and_last_shows() -> void:
	var foot: float = -get_tree().root.get_visible_rect().size.y / 2.0
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	assert_bool(_run_until_visible(true)).is_true()
	assert_float(_get_upper_end()).is_less(foot)

	_run(SETTLED)
	assert_float(_get_upper_end()).is_greater(foot)

	_stack.show_page(NotebookStack.LANDING)
	assert_bool(_run_until_visible(false)).is_true()
	assert_float(_get_upper_end()).is_less(foot)


func test_closed_just_before_it_lands_the_strip_still_lies_somewhere() -> void:
	_page.config = _page.config.duplicate()
	_page.config.come = Vector2(0.0, 0.5)
	_page.config.leave = Vector2(0.0, 0.5)
	_page.open(0.0, false)
	for frame: int in 28:
		_page.step(FRAME)

	_page.close(false)

	for frame: int in 10:
		_page.step(FRAME)
		assert_bool(_page.transform.is_finite()).is_true()


func test_the_note_of_the_first_level_comes_out_once_the_strip_is_in() -> void:
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	_run(1.0)
	assert_bool(_note.is_visible_in_tree()).is_false()

	_run(SETTLED)

	assert_bool(_note.is_visible_in_tree()).is_true()
	assert_str(_written(^"%Name")).is_equal("First")


func test_the_note_tells_the_best_results() -> void:
	_open()

	assert_str(_written(^"%Results/Result1/Score")).is_equal("1,250")
	assert_str(_written(^"%Results/Result1/Shots")).is_equal("1 shot")
	assert_str(_written(^"%Results/Result2/Shots")).is_equal("4 shots")
	assert_str(_written(^"%Results/Result2/Time")).is_equal("1:05")
	# One from before there were scores.
	assert_str(_written(^"%Results/Result2/Score")).is_equal("-")


func test_pulled_up_the_strip_brings_the_next_level() -> void:
	_open()

	_pull_to_next()
	assert_bool(_note.is_visible_in_tree()).is_false()
	_run(SETTLED)

	assert_bool(_note.is_visible_in_tree()).is_true()
	assert_str(_written(^"%Name")).is_equal("Second")
	assert_array(_played).is_empty()


func test_a_drag_on_the_bare_page_slides_the_strip_too() -> void:
	_open()

	_screen.press(0, _on(BARE_PAGE))
	_screen.drag(0, _on(BARE_PAGE + Vector2(0.0, 100.0)))
	_screen.release(0)
	_run(SETTLED)

	assert_str(_written(^"%Name")).is_not_equal("First")
	assert_str(_stack.page).is_equal(NotebookStack.SINGLE_HOLE)


func test_the_sticker_on_the_note_plays_its_level() -> void:
	_open()

	_screen.tap(0, _on(STICKER))

	assert_array(_played).is_equal([&"first"] as Array[StringName])


func test_a_tap_on_another_photo_brings_it_and_a_second_one_plays_it() -> void:
	_open()
	_screen.tap(0, _on(NEXT_PHOTO))
	_run(SETTLED)
	assert_array(_played).is_empty()

	_screen.tap(0, _on(PHOTO))

	assert_array(_played).is_equal([&"second"] as Array[StringName])


func test_a_locked_level_shows_its_note_and_cannot_be_played() -> void:
	_open()
	_pull_to_next()
	_run(SETTLED)
	_pull_to_next()
	_run(SETTLED)

	_screen.tap(0, _on(STICKER))
	_screen.tap(0, _on(PHOTO))

	assert_str(_written(^"%Name")).is_equal("Third")
	assert_array(_played).is_empty()


func test_back_from_a_level_the_strip_stands_where_it_was_left() -> void:
	_open()
	_pull_to_next()
	_run(SETTLED)

	_stack.show_page(NotebookStack.AWAY)
	_run(SETTLED)
	assert_bool(_page.is_visible_in_tree()).is_false()
	_open()

	assert_str(_written(^"%Name")).is_equal("Second")


func test_opened_again_on_its_way_out_the_strip_does_not_jump() -> void:
	_open()
	_pull_to_next()
	_run(SETTLED)
	_stack.show_page(NotebookStack.LANDING)
	_run(0.2)

	_open()

	assert_str(_written(^"%Name")).is_equal("Second")


func test_opened_later_the_strip_starts_at_its_first_photo() -> void:
	_open()
	_pull_to_next()
	_run(SETTLED)
	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	_open()

	assert_str(_written(^"%Name")).is_equal("First")


func test_with_reduced_motion_the_note_fades_in_its_place() -> void:
	_device.is_motion_reduced = true
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	for frame: int in FRAMES_TO_FADE:
		await get_tree().process_frame
		if _page.is_visible_in_tree():
			break
	_run(0.25)
	var place: float = _note.position.x
	assert_float(_note.shown).is_between(0.01, 0.99)

	_run(SETTLED)

	assert_float(_note.position.x).is_equal_approx(place, 0.01)
	assert_float(_note.shown).is_equal_approx(1.0, 0.01)


func test_it_tells_the_photo_that_passes_and_when_the_strip_rests() -> void:
	_open()
	var told: Array[String] = _listen()

	_pull_to_next()
	_run(SETTLED)

	assert_array(told).is_equal(["passed", "settled"])


func test_photos_that_pass_too_soon_after_each_other_are_not_told() -> void:
	_open()
	var told: Array[String] = _listen()

	# A photo each frame, from the first to the last and back.
	_screen.press(0, _on(PHOTO))
	for photo: int in [1, 2, 1, 0]:
		_screen.drag(0, _on(PHOTO + Vector2(0.0, 148.0 * photo)))
		_page.step(FRAME)

	assert_array(told).is_equal(["passed"])


func test_opened_and_closed_again_the_strip_tells_nothing() -> void:
	var told: Array[String] = _listen()

	_open()
	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	assert_array(told).is_empty()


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


## Returns what the page says of its strip, as it says it.
func _listen() -> Array[String]:
	var told: Array[String] = []
	_page.photo_passed.connect(func(_speed: float) -> void: told.append("passed"))
	_page.strip_settled.connect(func() -> void: told.append("settled"))
	return told


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stack._process(FRAME)


## Runs until the strip shows, or no longer does. False when that never comes.
func _run_until_visible(is_visible: bool) -> bool:
	for frame: int in roundi(SETTLED / FRAME):
		_run(FRAME)
		if _page.visible == is_visible:
			return true
	return false


## How far up the upper end of the strip is, from the middle of the screen.
func _get_upper_end() -> float:
	var turn: float = STRIP_HALF_LENGTH / STRIP_RADIUS
	var end := Vector3(0.0, sin(turn) * STRIP_RADIUS, (cos(turn) - 1.0) * STRIP_RADIUS)
	return (_page.global_transform * end).y


func _on(place: Vector2) -> Vector2:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(size.x / 2.0 + place.x, size.y - place.y)


func _written(path: NodePath) -> String:
	var note_print: Node = _note.get_node(^"%LevelNotePrint")
	return (note_print.get_node(path) as Label).text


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
