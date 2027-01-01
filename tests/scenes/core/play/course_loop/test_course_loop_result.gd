extends GdUnitTestSuite
## CourseLoop, at the end of a level: the result waits for the player and nobody plays meanwhile,
## the hole makes room for it and the HUD leaves, it says when the score is a new best, a completed
## level played again keeps its way on, and leaving there ends the course. CRS-03, FLOW-06,
## FRONT-05, SAVE-02, ARC-40.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const COURSE_LOOP: PackedScene = preload("res://scenes/core/play/course_loop/course_loop.tscn")
const STAIR: StringName = &"tower_stair"
const DUSK: StringName = &"stair_at_dusk"
const FOLDER: String = "user://test_course_loop_result"
const FRAME: float = 1.0 / 60.0

var _device: PretendDevice
var _loop: CourseLoop
var _result: ResultLoop
var _ended: Array[StringName] = []
var _outcomes: Array[StringName] = []
var _data: Dictionary = {}


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_ended = []
	_outcomes = []
	_loop = auto_free(COURSE_LOOP.instantiate())
	_result = _loop.get_node(^"%ResultLoop")
	add_child(_loop)
	_loop.has_focus = true
	_loop.level_ended.connect(
		func(played: CourseLevel, _how: LevelResult) -> void: _ended.append(played.id)
	)
	_loop.ended.connect(
		func(outcome: StringName, data: Dictionary) -> void:
			_outcomes.append(outcome)
			_data = data
	)


func after_test() -> void:
	SavedFolder.remove(FOLDER)


func test_the_result_waits_for_the_player_and_nobody_plays_meanwhile() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	_send_the_end(true)

	assert_bool(_result.is_running).is_true()
	assert_bool(_result.controller.enabled).is_true()
	assert_bool(_loop.level_loop.controller.enabled).is_false()
	assert_bool(_loop.controller.enabled).is_false()
	assert_bool(_loop.transition.is_under_way).is_false()

	_loop.has_focus = false
	assert_bool(_result.controller.enabled).is_false()


func test_a_completed_level_played_again_keeps_its_way_on() -> void:
	var played_again: Array[Array] = _listen_to_replays()
	var progressed: Array[StringName] = []
	_loop.level_progressed.connect(
		func(course_level: CourseLevel, _progress: LevelProgress) -> void:
			progressed.append(course_level.id)
	)
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	_send_the_end(true)
	_result.end(ResultLoop.RETRY)
	assert_bool(_loop.level_loop.controller.enabled).is_true()
	_loop.level_loop.progressed.emit(LevelProgress.new())
	_send_the_end(false)
	_go_on()
	while _loop.transition.is_under_way:
		_loop.transition._process(FRAME)
	_loop.level_loop.progressed.emit(LevelProgress.new())

	assert_array(_ended).is_equal([&"first"])
	assert_array(played_again).is_equal([[&"first", false, true]])
	assert_array(progressed).is_equal([&"second"])


func test_a_level_left_at_its_end_ends_the_course_there() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	_send_the_end(true)
	_result.end(ResultLoop.LEFT)

	assert_array(_ended).is_equal([&"first"])
	assert_array(_outcomes).is_equal([CourseLoop.LEFT])
	assert_bool(_data[CourseLoop.IS_FROM_RESULT]).is_true()
	assert_bool(_loop.transition.is_under_way).is_false()


func test_left_at_its_end_the_level_stays_up_for_the_menu_to_take_it() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	_send_the_end(true)
	_result.presence_changed.emit(1.0)
	_result.end(ResultLoop.LEFT)

	_result.presence_changed.emit(0.5)

	assert_float(_loop.level_loop.hole.picture_lift).is_equal(_loop.result_lift)


func test_started_again_at_a_result_the_level_is_played() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	_send_the_end(true)

	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})

	assert_bool(_result.is_running).is_false()
	assert_bool(_loop.level_loop.controller.enabled).is_true()


func test_the_level_makes_room_for_its_result_and_its_hud_leaves() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	_send_the_end(false)
	_result.presence_changed.emit(1.0)
	assert_float(_loop.level_loop.hud_presence).is_zero()

	_result.end(ResultLoop.RETRY)
	_result.presence_changed.emit(0.0)
	assert_float(_loop.level_loop.hud_presence).is_equal(1.0)

	_send_the_end(true)
	_result.presence_changed.emit(1.0)
	_go_on()
	_result.presence_changed.emit(0.5)
	assert_float(_loop.level_loop.hud_presence).is_zero()


func test_a_score_is_a_new_best_when_it_beats_the_ones_before() -> void:
	_loop.records = Progress.new(FOLDER)
	_loop.records.level_ended(STAIR, LevelResult.new(2, 9.0, true, 500))
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	var starts: Array[bool] = []
	for total: int in [400, 900]:
		_send_a_score(total)
		await get_tree().process_frame
		starts.append(_is_new_best_written())
		_result.end(ResultLoop.RETRY)

	assert_array(starts).is_equal([false, true])


## The second level follows the first, and failing it leads to the rescue.
func _course_with_a_branch() -> Course:
	var course := Course.new()
	course.levels = [
		CourseLevel.new(&"first", STAIR),
		CourseLevel.new(&"second", DUSK, [CourseTransition.new(&"first")]),
		CourseLevel.new(
			&"rescue", STAIR, [CourseTransition.new(&"second", [FailedTransitionCondition.new()])]
		),
	]
	return course


func _go_on() -> void:
	_result.end(ResultLoop.NEXT)


## The notebook the last level ended on.
func _shown_notebook() -> ResultNotebook:
	return _result.get_node(^"%PaperStage").get_child(-1)


func _send_the_end(is_completed: bool) -> void:
	var outcome: StringName = LevelGameLoop.COMPLETED if is_completed else LevelGameLoop.FAILED
	_loop.level_loop.end(outcome, {LevelGameLoop.RESULT: LevelResult.new(3, 20.0, is_completed)})


## Ends the level with a score of [param total], and shows at once how it ends.
func _send_a_score(total: int) -> void:
	var score := LevelScore.new()
	score.parts = [ScorePart.new(ScorePart.Kind.SHOTS, total, 1.0, 0.0)]
	_device.is_motion_reduced = true
	var data: Dictionary = {
		LevelGameLoop.RESULT: LevelResult.new(1, 5.0, true, total), LevelGameLoop.SCORE: score
	}
	_loop.level_loop.end(LevelGameLoop.COMPLETED, data)


func _is_new_best_written() -> bool:
	var words: CanvasItem = _shown_notebook().get_node(^"%ResultPagePrint").get_node(^"%NewBest")
	return words.modulate.a > 0.0


## Returns the list that each level played again goes into: its id, whether it was completed, and
## whether the course goes on from a completed one.
func _listen_to_replays() -> Array[Array]:
	var replays: Array[Array] = []
	_loop.level_replayed.connect(
		func(played: CourseLevel, result: LevelResult, way_on: LevelResult) -> void:
			replays.append([played.id, result.is_completed, way_on.is_completed])
	)
	return replays
