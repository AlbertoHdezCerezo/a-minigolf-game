extends GdUnitTestSuite
## CourseProgress: it follows a run of a course level by level and keeps the way taken; a failed
## level is played again unless the course has a way for it; the run is over when nothing follows;
## and a level other than the one reached starts a new run. SAVE-01, ARC-32.

var _course: Course
var _progress: CourseProgress


func before_test() -> void:
	_progress = CourseProgress.new()
	_course = Course.new()
	_course.levels = [
		CourseLevel.new(&"first", &"tower_stair"),
		CourseLevel.new(&"second", &"tower_stair", [CourseTransition.new(&"first")]),
		CourseLevel.new(
			&"rescue",
			&"tower_stair",
			[CourseTransition.new(&"second", [FailedTransitionCondition.new()])]
		),
	]


func test_no_run_is_in_progress_before_the_first_level() -> void:
	assert_object(_progress.current()).is_null()


func test_a_completed_level_is_kept_and_the_next_one_is_reached() -> void:
	_end(&"first", true)

	assert_array(_way()).is_equal(["first", "second"])
	assert_int(_progress.levels[0].state).is_equal(LevelProgress.State.COMPLETED)
	assert_int(_progress.levels[0].shots).is_equal(3)
	assert_float(_progress.levels[0].seconds).is_equal_approx(20.0, 0.001)
	assert_str(_progress.current().course_level).is_equal("second")
	assert_int(_progress.current().shots).is_equal(0)


func test_a_failed_level_with_no_way_on_is_played_again_from_the_start() -> void:
	_progress.level_progressed(_course.find(&"first"), _shots(4))
	_end(&"first", false)

	assert_array(_way()).is_equal(["first"])
	assert_int(_progress.current().shots).is_equal(0)


func test_a_failed_level_with_a_way_on_is_part_of_the_way_taken() -> void:
	_end(&"first", true)
	_end(&"second", false)

	assert_array(_way()).is_equal(["first", "second", "rescue"])
	assert_int(_progress.levels[1].state).is_equal(LevelProgress.State.FAILED)


func test_the_run_is_over_when_no_level_follows() -> void:
	_end(&"first", true)
	_end(&"second", true)

	assert_array(_way()).is_equal(["first", "second"])
	assert_object(_progress.current()).is_null()


func test_a_level_under_way_is_kept_as_it_stands() -> void:
	_end(&"first", true)
	_progress.level_progressed(_course.find(&"second"), _shots(2))

	assert_array(_way()).is_equal(["first", "second"])
	assert_int(_progress.current().shots).is_equal(2)


func test_another_level_than_the_one_reached_starts_a_new_run() -> void:
	_end(&"first", true)
	_progress.level_progressed(_course.find(&"first"), _shots(1))

	assert_array(_way()).is_equal(["first"])


func test_a_finished_run_starts_anew_with_the_next_level_played() -> void:
	_end(&"first", true)
	_end(&"second", true)
	_end(&"first", true)

	assert_array(_way()).is_equal(["first", "second"])
	assert_str(_progress.current().course_level).is_equal("second")


func test_a_level_played_again_keeps_the_way_taken() -> void:
	_end(&"first", true)
	_progress.level_replayed(_course, _course.find(&"first"), LevelResult.new(1, 9.0, true))

	assert_array(_way()).is_equal(["first", "second"])
	assert_int(_progress.levels[0].shots).is_equal(1)
	assert_str(_progress.current().course_level).is_equal("second")


func test_a_level_played_again_can_open_another_way() -> void:
	_end(&"first", true)
	_end(&"second", false)
	_progress.level_replayed(_course, _course.find(&"second"), LevelResult.new(1, 9.0, true))

	assert_array(_way()).is_equal(["first", "second"])
	assert_object(_progress.current()).is_null()


func test_the_last_level_played_again_leaves_the_run_over() -> void:
	_end(&"first", true)
	_end(&"second", true)
	_progress.level_replayed(_course, _course.find(&"second"), LevelResult.new(1, 9.0, true))

	assert_array(_way()).is_equal(["first", "second"])
	assert_object(_progress.current()).is_null()


func _end(id: StringName, is_completed: bool) -> void:
	_progress.level_ended(_course, _course.find(id), LevelResult.new(3, 20.0, is_completed))


func _shots(count: int) -> LevelProgress:
	var level_progress := LevelProgress.new()
	level_progress.shots = count
	return level_progress


func _way() -> Array:
	return _progress.levels.map(
		func(level: LevelProgress) -> String: return String(level.course_level)
	)
