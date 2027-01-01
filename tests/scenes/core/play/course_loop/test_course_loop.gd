extends GdUnitTestSuite
## CourseLoop, with the levels of the game: it goes from one level to the next the course says, and
## ends after the last; it takes the branch a result opens, plays a failed level again when none
## does, and starts at any course level; it says how each level ended before the next one starts;
## the focus stays with the level being played, and nobody has it on the way to the next, which a
## press hurries; a course that cannot go on is finished, and one started again on that way starts
## at once; it goes on from how far its level was played, and says how far that is; and a level that
## is left ends it. CRS-02, CRS-03, FLOW-02, FLOW-06, FLOW-07, SAVE-01, ARC-25, ARC-29, ARC-34.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const COURSE_LOOP: PackedScene = preload("res://scenes/core/play/course_loop/course_loop.tscn")
const STAIR: StringName = &"tower_stair"
const DUSK: StringName = &"stair_at_dusk"
const NOWHERE: StringName = &"nowhere"
const FRAME: float = 1.0 / 60.0

var _device: PretendDevice
var _loop: CourseLoop
var _result: ResultLoop
## The id of each course level that ended, with the name of the biome in place at that moment.
var _ended: Array[Array] = []
var _outcomes: Array[StringName] = []


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_ended = []
	_outcomes = []
	_loop = COURSE_LOOP.instantiate()
	_result = _loop.get_node(^"%ResultLoop")
	add_child(_loop)
	auto_free(_loop)
	_loop.has_focus = true
	_loop.level_ended.connect(_on_level_ended)
	_loop.ended.connect(
		func(outcome: StringName, _data: Dictionary) -> void: _outcomes.append(outcome)
	)


func test_a_course_is_played_level_by_level_to_its_end() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	var first_biome: StringName = _loop.level_loop.hole.data.biome
	_end_level(true)
	var second_biome: StringName = _loop.level_loop.hole.data.biome

	assert_str(second_biome).is_not_equal(first_biome)
	assert_array(_outcomes).is_empty()
	assert_bool(_loop.level_loop.controller.enabled).is_true()

	_end_level(true)

	assert_array(_ended).is_equal([[&"first", true, first_biome], [&"second", true, second_biome]])
	assert_array(_outcomes).is_equal([CourseLoop.FINISHED])
	assert_bool(_loop.level_loop.controller.enabled).is_false()


func test_nobody_plays_until_the_next_level_is_in_place() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	var build: HoleBuild = _loop.level_loop.hole.build
	_send_the_end(true)
	_go_on()
	var changed: bool = false
	while _loop.transition.is_under_way:
		assert_bool(_loop.level_loop.controller.enabled).is_false()
		_loop.has_focus = true
		assert_bool(_loop.level_loop.controller.enabled).is_false()
		_loop.transition._process(FRAME)
		changed = changed or _loop.level_loop.hole.build != build

	assert_bool(changed).is_true()
	assert_bool(_loop.level_loop.controller.enabled).is_true()


func test_a_press_hurries_the_way_to_the_next_level_and_plays_nothing() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	assert_bool(_loop.controller.enabled).is_false()
	var usual: int = _frames_to_the_next_level()

	_loop.start()
	_send_the_end(true)
	_go_on()
	assert_bool(_loop.controller.enabled).is_true()
	FakeTouchScreen.new(get_viewport()).press(0, Vector2(200.0, 400.0))

	assert_int(_frames_on_the_way()).is_less(usual / 2)
	assert_bool(_loop.controller.enabled).is_false()


func test_a_level_played_again_is_not_introduced_again() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	_send_the_end(false)
	_result.end(ResultLoop.RETRY)
	var title: LevelTitle = _loop.level_loop.get_node(^"HudLayer/LevelTitle")

	assert_bool(title.visible).is_false()
	assert_bool(_loop.level_loop.hole.ball.shown.visible).is_true()


func test_a_course_started_again_on_the_way_to_a_level_starts_at_once() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	var first_biome: StringName = _loop.level_loop.hole.data.biome
	_send_the_end(true)
	_go_on()
	_loop.start()

	assert_bool(_loop.transition.is_under_way).is_false()
	assert_str(_loop.level_loop.hole.data.biome).is_equal(first_biome)
	assert_bool(_loop.level_loop.controller.enabled).is_true()


func test_started_over_a_level_in_place_it_fades_to_one_ready_to_play() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	assert_float(_loop.snapshot.opacity).is_equal(0.0)

	_loop.start({CourseLoop.COURSE_LEVEL: &"second"})

	assert_float(_loop.snapshot.opacity).is_equal(1.0)
	assert_str(_loop.level_loop.hole.data.biome).is_equal(&"garden_at_dusk")
	assert_bool(_loop.level_loop.controller.enabled).is_true()

	await get_tree().create_timer(_loop.start_fade_time * 2.0).timeout
	assert_float(_loop.snapshot.opacity).is_equal(0.0)


func test_with_reduced_motion_the_calm_transition_leads_to_the_next_level() -> void:
	_device.is_motion_reduced = true
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	_send_the_end(true)
	_go_on()

	assert_bool(_loop.calm_transition.is_under_way).is_true()
	assert_bool(_loop.transition.is_under_way).is_false()
	assert_bool(_loop.level_loop.controller.enabled).is_false()

	while _loop.calm_transition.is_under_way:
		_loop.calm_transition._process(FRAME)
	assert_str(_loop.level_loop.hole.data.biome).is_equal(&"garden_at_dusk")
	assert_bool(_loop.level_loop.controller.enabled).is_true()


func test_a_failed_level_takes_the_branch_the_course_has_for_it() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch(), CourseLoop.COURSE_LEVEL: &"second"})
	_end_level(false)
	_end_level(true)

	assert_array(_ids_ended()).is_equal([&"second", &"rescue"])
	assert_array(_outcomes).is_equal([CourseLoop.FINISHED])


func test_a_failed_level_with_no_branch_is_played_again_on_the_same_hole() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	var build: HoleBuild = _loop.level_loop.hole.build
	_send_the_end(false)
	_result.end(ResultLoop.RETRY)

	assert_object(_loop.level_loop.hole.build).is_same(build)
	assert_bool(_loop.level_loop.is_running).is_true()
	assert_bool(_loop.level_loop.controller.enabled).is_true()

	_end_level(true)
	assert_array(_ids_ended()).is_equal([&"first", &"first"])


func test_a_level_that_is_left_ends_the_course_and_says_nothing_of_how_it_went() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})
	_loop.level_loop.end(LevelGameLoop.LEFT)

	assert_array(_ended).is_empty()
	assert_array(_outcomes).is_equal([CourseLoop.LEFT])
	assert_bool(_loop.transition.is_under_way).is_false()


func test_a_course_can_start_half_way() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch(), CourseLoop.COURSE_LEVEL: &"second"})
	_end_level(true)

	assert_array(_ids_ended()).is_equal([&"second"])
	assert_array(_outcomes).is_equal([CourseLoop.FINISHED])


func test_a_course_started_at_a_level_it_does_not_have_starts_at_its_first() -> void:
	var data: Dictionary = {
		CourseLoop.COURSE: _course_with_a_branch(), CourseLoop.COURSE_LEVEL: NOWHERE
	}
	await assert_error(_loop.start.bind(data)).is_push_warning(any())
	_end_level(true)

	assert_array(_ids_ended()).is_equal([&"first"])


func test_started_with_nothing_it_plays_the_same_course_from_its_first_level() -> void:
	_loop.start({CourseLoop.COURSE: _course_with_a_branch(), CourseLoop.COURSE_LEVEL: &"second"})
	_end_level(true)
	_loop.start()
	_end_level(true)

	assert_array(_ids_ended()).is_equal([&"second", &"first"])


func test_a_course_goes_on_from_the_progress_of_the_level_it_starts_at() -> void:
	var said: Array[Array] = []
	_loop.level_progressed.connect(
		func(course_level: CourseLevel, progress: LevelProgress) -> void:
			said.append([course_level.id, progress.shots])
	)
	var course: Course = _course_with_a_branch()
	_loop.start({CourseLoop.COURSE: course, CourseLoop.COURSE_LEVEL: &"second"})
	var progress: LevelProgress = _progress_beside_the_tee(&"second")
	var data: Dictionary = {
		CourseLoop.COURSE: course,
		CourseLoop.COURSE_LEVEL: &"second",
		CourseLoop.LEVEL_PROGRESS: progress,
	}
	_loop.start(data)
	var ball: Ball = _loop.level_loop.hole.ball

	assert_vector(ball.global_position).is_equal_approx(progress.ball_position, Vector3.ONE * 0.001)

	var controller: LevelGameController = _loop.level_loop.controller
	controller.reset_requested.emit()

	assert_array(said).is_equal([[&"second", 0]])


func test_the_progress_of_another_level_is_left_out() -> void:
	var course: Course = _course_with_a_branch()
	_loop.start({CourseLoop.COURSE: course})
	var on_the_tee: Vector3 = _loop.level_loop.hole.ball.global_position
	var progress: LevelProgress = _progress_beside_the_tee(&"second")
	_loop.start({CourseLoop.COURSE: course, CourseLoop.LEVEL_PROGRESS: progress})

	assert_vector(_loop.level_loop.hole.ball.global_position).is_equal(on_the_tee)


func test_without_the_focus_the_level_waits() -> void:
	_loop.has_focus = false
	_loop.start({CourseLoop.COURSE: _course_with_a_branch()})

	assert_bool(_loop.level_loop.is_running).is_true()
	assert_bool(_loop.level_loop.controller.enabled).is_false()


func test_a_course_with_no_first_level_is_finished_at_once() -> void:
	await (
		assert_error(func() -> void: _loop.start({CourseLoop.COURSE: Course.new()}))
		. is_push_error(any())
	)

	assert_array(_outcomes).is_equal([CourseLoop.FINISHED])


func test_a_course_is_finished_where_a_level_cannot_be_read() -> void:
	var course := Course.new()
	course.levels = [
		CourseLevel.new(&"first", STAIR),
		CourseLevel.new(&"lost", NOWHERE, [CourseTransition.new(&"first")]),
		CourseLevel.new(&"last", DUSK, [CourseTransition.new(&"lost")]),
	]
	var was_under_way: Array[bool] = []
	_loop.ended.connect(
		func(_outcome: StringName, _data: Dictionary) -> void:
			was_under_way.append(_loop.transition.is_under_way)
	)
	_loop.start({CourseLoop.COURSE: course})
	await assert_error(_end_level.bind(true)).is_push_error(any())

	assert_array(_ids_ended()).is_equal([&"first"])
	assert_array(_outcomes).is_equal([CourseLoop.FINISHED])
	assert_array(was_under_way).is_equal([false])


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


## Two shots into the level in place, with the ball a little beside its tee.
func _progress_beside_the_tee(id: StringName) -> LevelProgress:
	var hole: Hole = _loop.level_loop.hole
	var progress := LevelProgress.new(id)
	progress.shots = 2
	progress.seconds = 9.0
	progress.ball_position = hole.ball.global_position + Vector3(0.02, 0.0, 0.0)
	progress.replay = LevelReplay.new(hole.data.fingerprint())
	return progress


## Ends the level being played as it would end itself, and goes on from its result as the player
## can: to the next level, waiting for it to be in place, back to the tee, or away.
func _end_level(is_completed: bool) -> void:
	_send_the_end(is_completed)
	var has_next: bool = (_shown_notebook().get_node(^"%Next") as PaperSticker).visible
	if has_next:
		_go_on()
		while _loop.transition.is_under_way:
			_loop.transition._process(FRAME)
	else:
		_result.end(ResultLoop.LEFT if is_completed else ResultLoop.RETRY)


func _go_on() -> void:
	_result.end(ResultLoop.NEXT)


func _frames_to_the_next_level() -> int:
	_send_the_end(true)
	_go_on()
	return _frames_on_the_way()


func _frames_on_the_way() -> int:
	var frames: int = 0
	while _loop.transition.is_under_way:
		_loop.transition._process(FRAME)
		frames += 1
	return frames


## The notebook the last level ended on.
func _shown_notebook() -> ResultNotebook:
	return _result.get_node(^"%PaperStage").get_child(-1)


func _send_the_end(is_completed: bool) -> void:
	var outcome: StringName = LevelGameLoop.COMPLETED if is_completed else LevelGameLoop.FAILED
	_loop.level_loop.end(outcome, {LevelGameLoop.RESULT: LevelResult.new(3, 20.0, is_completed)})


func _ids_ended() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: Array in _ended:
		ids.append(entry[0])
	return ids


func _on_level_ended(course_level: CourseLevel, result: LevelResult) -> void:
	_ended.append([course_level.id, result.is_completed, _loop.level_loop.hole.data.biome])
