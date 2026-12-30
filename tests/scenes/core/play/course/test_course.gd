extends GdUnitTestSuite
## Course: it says where it starts, what leads to a course level and what follows one, given
## how it ended. Ways split and join, and the first that is open is taken. CRS-01, CRS-02,
## CRS-03.
##
## The course of the tests: from the stair, at most 3 shots lead to the hard one, any other
## completed level to the dusk one, and both of them to the last. Failing the dusk one leads
## to the rest, and so to the last.

const DONE_WELL: int = 2
const DONE_POORLY: int = 6

var _course: Course


func before_test() -> void:
	_course = Course.new()
	_course.levels = [
		CourseLevel.new(&"stair", &"tower_stair"),
		CourseLevel.new(
			&"hard",
			&"tower_stair_5",
			[CourseTransition.new(&"stair", [ShotsAtMostTransitionCondition.new(3)])]
		),
		CourseLevel.new(&"dusk", &"tower_stair_dusk", [CourseTransition.new(&"stair")]),
		CourseLevel.new(
			&"rest", &"garden", [CourseTransition.new(&"dusk", [FailedTransitionCondition.new()])]
		),
		(
			CourseLevel
			. new(
				&"last",
				&"last_light",
				[
					CourseTransition.new(&"hard"),
					CourseTransition.new(&"dusk"),
					CourseTransition.new(&"rest"),
				]
			)
		),
	]


func test_a_course_starts_with_the_level_no_way_leads_to() -> void:
	_course.levels.reverse()

	assert_str(_course.first().id).is_equal("stair")


func test_a_course_of_one_level_ends_once_it_is_completed() -> void:
	var course: Course = Course.of_one(&"stair")

	var only: CourseLevel = course.first()
	assert_str(only.level).is_equal("stair")
	assert_object(course.next_after(only, LevelResult.new(9, 9.0, false))).is_same(only)
	assert_object(course.next_after(only, LevelResult.new(1, 1.0, true))).is_null()


func test_a_course_of_no_levels_has_no_first() -> void:
	assert_object(Course.new().first()).is_null()


func test_a_course_level_is_found_by_its_id() -> void:
	assert_object(_course.find(&"dusk")).is_same(_course.levels[2])


func test_an_id_the_course_does_not_have_finds_nothing() -> void:
	assert_object(_course.find(&"nowhere")).is_null()


func test_the_first_way_that_is_open_is_taken(
	played: StringName,
	shots: int,
	is_completed: bool,
	next: StringName,
	_test_parameters := [
		[&"stair", DONE_WELL, true, &"hard"],
		[&"stair", DONE_POORLY, true, &"dusk"],
		[&"hard", DONE_POORLY, true, &"last"],
		[&"dusk", DONE_POORLY, true, &"last"],
		[&"dusk", DONE_POORLY, false, &"rest"],
	]
) -> void:
	var result := LevelResult.new(shots, 30.0, is_completed)

	assert_str(_course.next_after(_level(played), result).id).is_equal(next)


func test_the_order_of_the_course_says_which_open_way_is_first() -> void:
	_course.levels.reverse()

	var next: CourseLevel = _course.next_after(_level(&"stair"), LevelResult.new(1, 5.0, true))

	assert_str(next.id).is_equal("dusk")


func test_a_failed_level_with_no_way_for_failure_is_played_again() -> void:
	var stair: CourseLevel = _level(&"stair")

	assert_object(_course.next_after(stair, LevelResult.new(1, 5.0, false))).is_same(stair)


func test_a_completed_level_that_nothing_follows_ends_the_course() -> void:
	assert_object(_course.next_after(_level(&"last"), LevelResult.new(1, 5.0, true))).is_null()


func test_a_completed_level_with_no_open_way_ends_the_course() -> void:
	_course.levels = _course.levels.slice(0, 2)

	var result := LevelResult.new(DONE_POORLY, 30.0, true)

	assert_object(_course.next_after(_level(&"stair"), result)).is_null()


func test_a_level_played_again_goes_on_from_the_later_result() -> void:
	var poor := LevelResult.new(DONE_POORLY, 30.0, true)
	var good := LevelResult.new(DONE_WELL, 30.0, true)
	var failed := LevelResult.new(1, 5.0, false)
	var stair: CourseLevel = _level(&"stair")

	assert_object(_course.result_to_go_on_from(stair, poor, good)).is_same(good)
	assert_object(_course.result_to_go_on_from(stair, good, poor)).is_same(poor)
	assert_object(_course.result_to_go_on_from(stair, good, failed)).is_same(good)
	assert_object(_course.result_to_go_on_from(_level(&"dusk"), failed, good)).is_same(good)


func test_a_level_played_again_closes_no_way() -> void:
	_course.levels = _course.levels.slice(0, 2)
	var good := LevelResult.new(DONE_WELL, 30.0, true)
	var poor := LevelResult.new(DONE_POORLY, 30.0, true)

	assert_object(_course.result_to_go_on_from(_level(&"stair"), good, poor)).is_same(good)


func test_the_levels_that_lead_to_one_can_be_read() -> void:
	assert_array(_ids(_course.levels_before(_level(&"last")))).is_equal([&"hard", &"dusk", &"rest"])
	assert_array(_ids(_course.levels_before(_level(&"stair")))).is_empty()


func test_the_levels_that_can_follow_one_can_be_read() -> void:
	assert_array(_ids(_course.levels_after(_level(&"stair")))).is_equal([&"hard", &"dusk"])
	assert_array(_ids(_course.levels_after(_level(&"last")))).is_empty()


func _level(id: StringName) -> CourseLevel:
	for course_level: CourseLevel in _course.levels:
		if course_level.id == id:
			return course_level
	return null


func _ids(course_levels: Array[CourseLevel]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for course_level: CourseLevel in course_levels:
		ids.append(course_level.id)
	return ids
