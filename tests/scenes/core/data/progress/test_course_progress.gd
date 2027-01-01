extends GdUnitTestSuite
## CourseProgress: it follows a run of a course level by level, told which one follows, and keeps
## the way taken with the result of each level; a level that follows itself is played again; the
## run is over when nothing follows; and a level other than the one reached starts a new run.
## SAVE-01, ARC-32, ARC-41.

const NONE: StringName = &""

var _progress: CourseProgress


func before_test() -> void:
	_progress = CourseProgress.new()


func test_no_run_is_in_progress_before_the_first_level() -> void:
	assert_object(_progress.current).is_null()
	assert_dict(_progress.results.levels).is_empty()


func test_a_level_that_ended_keeps_its_result_and_the_next_one_is_reached() -> void:
	var result := LevelResult.new(3, 20.0, true, 1160)

	_progress.level_ended(&"first", result, &"second")

	assert_array(_way()).is_equal([&"first"])
	assert_object(_progress.results.levels[&"first"]).is_same(result)
	assert_str(_progress.current.course_level).is_equal("second")
	assert_int(_progress.current.shots).is_equal(0)


func test_a_level_that_follows_itself_is_played_again_from_the_start() -> void:
	_progress.level_progressed(&"first", _shots(4))

	_end(&"first", false, &"first")

	assert_array(_way()).is_empty()
	assert_str(_progress.current.course_level).is_equal("first")
	assert_int(_progress.current.shots).is_equal(0)


func test_a_failed_level_with_a_way_on_is_part_of_the_way_taken() -> void:
	_end(&"first", true, &"second")
	_end(&"second", false, &"rescue")

	assert_array(_way()).is_equal([&"first", &"second"])
	assert_bool(_progress.results.levels[&"second"].is_completed).is_false()
	assert_str(_progress.current.course_level).is_equal("rescue")


func test_the_run_is_over_when_no_level_follows() -> void:
	_end(&"first", true, &"second")
	_end(&"second", true, NONE)

	assert_array(_way()).is_equal([&"first", &"second"])
	assert_object(_progress.current).is_null()


func test_a_level_under_way_is_kept_as_it_stands() -> void:
	_end(&"first", true, &"second")
	var stands: LevelProgress = _shots(2)

	_progress.level_progressed(&"second", stands)

	assert_array(_way()).is_equal([&"first"])
	assert_object(_progress.current).is_same(stands)
	assert_str(stands.course_level).is_equal("second")


func test_another_level_than_the_one_reached_starts_a_new_run() -> void:
	_end(&"first", true, &"second")

	_progress.level_progressed(&"first", _shots(1))

	assert_array(_way()).is_empty()
	assert_str(_progress.current.course_level).is_equal("first")


func test_a_finished_run_starts_anew_with_the_next_level_played() -> void:
	_end(&"first", true, &"second")
	_end(&"second", true, NONE)

	_end(&"first", true, &"second")

	assert_array(_way()).is_equal([&"first"])
	assert_str(_progress.current.course_level).is_equal("second")


func test_a_level_played_again_keeps_the_way_taken() -> void:
	_end(&"first", true, &"second")
	var way_on := LevelResult.new(1, 9.0, true)

	_progress.level_replayed(&"first", way_on, &"second")

	assert_array(_way()).is_equal([&"first"])
	assert_object(_progress.results.levels[&"first"]).is_same(way_on)
	assert_str(_progress.current.course_level).is_equal("second")


func test_a_level_played_again_can_open_another_way() -> void:
	_end(&"first", true, &"second")
	_end(&"second", false, &"rescue")

	_progress.level_replayed(&"second", LevelResult.new(1, 9.0, true), NONE)

	assert_array(_way()).is_equal([&"first", &"second"])
	assert_bool(_progress.results.levels[&"second"].is_completed).is_true()
	assert_object(_progress.current).is_null()


func test_the_last_level_played_again_leaves_the_run_over() -> void:
	_end(&"first", true, &"second")
	_end(&"second", true, NONE)

	_progress.level_replayed(&"second", LevelResult.new(1, 9.0, true), NONE)

	assert_array(_way()).is_equal([&"first", &"second"])
	assert_object(_progress.current).is_null()


func _end(id: StringName, is_completed: bool, next: StringName) -> void:
	_progress.level_ended(id, LevelResult.new(3, 20.0, is_completed), next)


func _shots(count: int) -> LevelProgress:
	var level_progress := LevelProgress.new()
	level_progress.shots = count
	return level_progress


func _way() -> Array[StringName]:
	return _progress.results.levels.keys()
