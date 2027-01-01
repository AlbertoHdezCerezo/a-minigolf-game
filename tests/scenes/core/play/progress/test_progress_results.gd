extends GdUnitTestSuite
## Progress, with results and replays: the run of a course keeps the score of each level that is
## over; neither it nor a record keeps the replay of a result, and the level under way keeps its
## own; a level played again goes on as the course says; and files saved before there were replays
## still open, and are saved again as the format of today. SAVE-01, SAVE-02, SAVE-03, ARC-32,
## ARC-41.

const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const FOLDER: String = "user://test_progress_results"
const COURSE_FILE: String = FOLDER + "/courses/journey.json"
const LEVEL_FILE: String = FOLDER + "/levels/stair.json"
const JOURNEY: StringName = &"journey"
const STAIR: StringName = &"stair"

var _course: Course
var _progress: Progress


func before_test() -> void:
	_progress = Progress.new(FOLDER)
	_course = Course.new()
	_course.levels = [
		CourseLevel.new(&"first", STAIR),
		CourseLevel.new(&"second", &"dusk", [CourseTransition.new(&"first")]),
	]


func after_test() -> void:
	SavedFolder.remove(FOLDER)


func test_the_run_of_a_course_remembers_the_score_of_each_level_that_is_over() -> void:
	var result := LevelResult.new(2, 14.5, true, 1160)
	_progress.course_level_ended(JOURNEY, _course, _course.first(), result)

	var results: CourseResult = Progress.new(FOLDER).of_course(JOURNEY).results
	assert_str(results.course).is_equal("journey")
	assert_array(results.levels.keys()).is_equal([&"first"])
	assert_int(results.levels[&"first"].score).is_equal(1160)
	assert_int(results.levels[&"first"].shots).is_equal(2)


func test_neither_the_run_nor_the_record_keeps_the_replay_of_a_result() -> void:
	var result := LevelResult.new(2, 14.5, true, 1160)
	result.replay = LevelReplay.new("abc")

	_progress.course_level_ended(JOURNEY, _course, _course.first(), result)

	assert_object(_progress.of_course(JOURNEY).results.levels[&"first"].replay).is_null()
	assert_object(_progress.of_level(STAIR).best[0].replay).is_null()
	assert_object(result.replay).is_not_null()


func test_a_level_under_way_is_there_with_its_replay_the_next_time() -> void:
	var level_progress := LevelProgress.new()
	level_progress.shots = 1
	level_progress.replay = LevelReplay.new("abc")
	level_progress.replay.shots = [ShotRecording.new()]
	_progress.course_level_progressed(JOURNEY, _course.first(), level_progress)

	var reached: LevelProgress = Progress.new(FOLDER).of_course(JOURNEY).current
	assert_str(reached.replay.hole_fingerprint).is_equal("abc")
	assert_int(reached.replay.shots.size()).is_equal(1)


func test_a_level_played_again_goes_on_as_the_course_says() -> void:
	_end_the_first(true)
	var way_on := LevelResult.new(1, 9.0, true, 1500)

	_progress.course_level_replayed(JOURNEY, _course, _course.first(), way_on, way_on)

	var saved := Progress.new(FOLDER)
	var again: CourseProgress = saved.of_course(JOURNEY)
	assert_int(again.results.levels[&"first"].score).is_equal(1500)
	assert_str(again.current.course_level).is_equal("second")
	assert_int(saved.of_level(STAIR).best.size()).is_equal(2)


func test_a_run_and_a_record_saved_before_there_were_replays_still_open() -> void:
	_put(
		COURSE_FILE,
		(
			'{ "version": 1, "levels": ['
			+ '{ "id": "first", "state": "completed", "shots": 2, "seconds": 14.5 },'
			+ '{ "id": "second", "state": "playing", "shots": 1, "seconds": 6.0,'
			+ ' "ball": [0.1, 0.8, 0.3], "hole": "abc",'
			+ ' "best_shot": { "points": [[0, 0.1, 0.8, 0.3]] } } ] }'
		)
	)
	_put(LEVEL_FILE, '{ "version": 1, "unlocked": true, "best": [{ "shots": 2, "seconds": 9 }] }')

	var run: CourseProgress = _progress.of_course(JOURNEY)
	assert_array(run.results.levels.keys()).is_equal([&"first"])
	assert_str(run.current.course_level).is_equal("second")
	assert_int(run.current.replay.shots.size()).is_equal(1)
	var record: LevelRecord = _progress.of_level(STAIR)
	assert_bool(record.is_unlocked).is_true()
	assert_int(record.best[0].shots).is_equal(2)


func test_a_run_saved_before_is_saved_again_as_the_format_of_today() -> void:
	_put(COURSE_FILE, '{ "version": 1, "levels": [{ "id": "first", "shots": 2 }] }')

	_progress.course_level_progressed(JOURNEY, _course.first(), LevelProgress.new())

	assert_str(FileAccess.get_file_as_string(COURSE_FILE)).contains('"version": 2')
	assert_bool(FileAccess.file_exists(COURSE_FILE + FileLibrary.SET_ASIDE)).is_false()


func _end_the_first(is_completed: bool) -> void:
	var result := LevelResult.new(3, 20.0, is_completed)
	_progress.course_level_ended(JOURNEY, _course, _course.first(), result)


func _put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
