extends GdUnitTestSuite
## Journey: it stands at the level reached, or at the first when none is under way; it goes on from
## there with what was played; a new one begins at the first level and keeps the records; and a
## level reached that is gone or cannot be read leaves it at the first; and it tells which levels it
## has; and it remembers the score of each level it finished. MODE-02, MODE-04, SAVE-01, ARC-30.

const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const FOLDER: String = "user://test_journey"
const MADE_COURSE: String = FOLDER + "/made.json"
const FIRST: StringName = &"tower_stair"
const SECOND: StringName = &"stair_at_dusk"

var _course: Course
var _journey: Journey


func before_test() -> void:
	_course = Course.store.load_from(Journey.COURSE).value
	_journey = Journey.new(Progress.new(FOLDER))


func after_test() -> void:
	SavedFolder.remove(FOLDER)


func test_a_new_player_stands_at_the_first_level_with_none_under_way() -> void:
	assert_bool(_journey.is_under_way()).is_false()
	assert_str(_journey.level().id).is_equal(FIRST)
	assert_bool(_journey.resume().has(CourseLoop.COURSE_LEVEL)).is_false()


func test_a_level_completed_leads_to_the_next_one() -> void:
	_end(FIRST, true)

	assert_bool(_journey.is_under_way()).is_true()
	assert_str(_journey.level().id).is_equal(SECOND)
	assert_str(_journey.resume()[CourseLoop.COURSE_LEVEL]).is_equal(SECOND)


func test_a_journey_under_way_remembers_the_score_of_each_level_it_finished() -> void:
	_journey.level_ended(_course.find(FIRST), LevelResult.new(2, 14.5, true, 1160))

	var results: CourseResult = Progress.new(FOLDER).of_course(Journey.ID).results
	assert_int(results.levels[FIRST].score).is_equal(1160)


func test_a_level_played_again_keeps_every_result_and_the_way_on() -> void:
	_end(FIRST, true)
	var way_on := LevelResult.new(3, 20.0, true)
	_journey.level_replayed(_course.find(FIRST), LevelResult.new(9, 90.0, false), way_on)
	_journey.level_replayed(_course.find(FIRST), LevelResult.new(1, 9.0, true), way_on)

	assert_str(_journey.level().id).is_equal(SECOND)
	assert_int(Progress.new(FOLDER).of_level(FIRST).best.size()).is_equal(2)


func test_it_goes_on_the_next_time_with_what_was_played() -> void:
	_play_a_shot()

	var again := Journey.new(Progress.new(FOLDER))
	var played: LevelProgress = again.resume()[CourseLoop.LEVEL_PROGRESS]
	assert_bool(again.is_under_way()).is_true()
	assert_int(played.shots).is_equal(1)


func test_at_its_end_it_stands_at_the_first_level_again() -> void:
	_end(FIRST, true)
	_end(SECOND, true)

	assert_bool(_journey.is_under_way()).is_false()
	assert_str(_journey.level().id).is_equal(FIRST)


func test_it_tells_its_levels_in_order_and_each_once() -> void:
	var course := Course.new()
	course.name = "Twice"
	course.levels = [
		CourseLevel.new(&"a", SECOND),
		CourseLevel.new(&"b", FIRST, [CourseTransition.new(&"a")]),
		CourseLevel.new(&"c", SECOND, [CourseTransition.new(&"b")]),
	]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	Course.store.save_to(course, MADE_COURSE)

	var journey := Journey.new(Progress.new(FOLDER), MADE_COURSE)

	assert_array(journey.level_ids()).is_equal([SECOND, FIRST] as Array[StringName])


func test_a_new_one_begins_at_the_first_level_and_keeps_the_records() -> void:
	_end(FIRST, true)

	var data: Dictionary = _journey.start()

	assert_bool(data.has(CourseLoop.COURSE_LEVEL)).is_false()
	assert_bool(_journey.is_under_way()).is_false()
	var record: LevelRecord = Progress.new(FOLDER).of_level(FIRST)
	assert_int(record.best.size()).is_equal(1)
	assert_bool(record.is_unlocked).is_true()


func test_a_failed_level_opens_nothing() -> void:
	_end(FIRST, false)

	assert_bool(Progress.new(FOLDER).of_level(FIRST).is_unlocked).is_false()


func test_a_level_reached_that_the_course_no_longer_has_leaves_it_at_the_first() -> void:
	var progress := Progress.new(FOLDER)
	progress.course_level_progressed(Journey.ID, CourseLevel.new(&"gone", FIRST), _a_shot())

	_assert_at_the_first(Journey.new(progress))


func test_a_level_reached_that_cannot_be_read_leaves_it_at_the_first() -> void:
	var course := Course.new()
	course.name = "Broken"
	course.levels = [
		CourseLevel.new(FIRST, FIRST),
		CourseLevel.new(SECOND, &"nowhere", [CourseTransition.new(FIRST)]),
	]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	Course.store.save_to(course, MADE_COURSE)
	var progress := Progress.new(FOLDER)
	progress.course_level_progressed(Journey.ID, course.find(SECOND), _a_shot())

	_assert_at_the_first(Journey.new(progress, MADE_COURSE))


func test_a_course_that_cannot_be_read_has_no_level() -> void:
	var progress := Progress.new(FOLDER)
	var made: Array[Journey] = []
	await (
		assert_error(func() -> void: made.append(Journey.new(progress, FOLDER + "/none.json")))
		. is_push_error(any())
	)

	assert_object(made[0].level()).is_null()


func _assert_at_the_first(journey: Journey) -> void:
	assert_bool(journey.is_under_way()).is_false()
	assert_str(journey.level().id).is_equal(FIRST)
	assert_bool(journey.resume().has(CourseLoop.COURSE_LEVEL)).is_false()


func _play_a_shot() -> void:
	_journey.level_progressed(_course.first(), _a_shot())


func _a_shot() -> LevelProgress:
	var level_progress := LevelProgress.new()
	level_progress.shots = 1
	return level_progress


func _end(id: StringName, is_completed: bool) -> void:
	_journey.level_ended(_course.find(id), LevelResult.new(3, 20.0, is_completed))
