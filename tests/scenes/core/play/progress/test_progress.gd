extends GdUnitTestSuite
## Progress: what happens is saved at once and is there the next time; the best results and what is
## unlocked outlive the run of a course; and a file that is missing or cannot be read counts as no
## progress, and is set aside before another takes its place. SAVE-01, SAVE-02, SAVE-03, MODE-04.

const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const FOLDER: String = "user://test_progress"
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


func test_a_new_player_has_no_progress() -> void:
	assert_object(_progress.of_course(JOURNEY).current()).is_null()
	assert_object(_progress.of_level(STAIR)).is_null()


func test_a_level_that_ended_is_there_the_next_time() -> void:
	_end_the_first(true)

	var again := Progress.new(FOLDER)
	assert_str(again.of_course(JOURNEY).current().course_level).is_equal("second")
	assert_int(again.of_level(STAIR).best[0].shots).is_equal(3)


func test_a_level_played_in_no_course_leaves_only_its_result() -> void:
	_progress.level_ended(STAIR, LevelResult.new(3, 20.0, true))

	var again := Progress.new(FOLDER)
	assert_int(again.of_level(STAIR).best[0].shots).is_equal(3)
	assert_array(again.of_course(JOURNEY).levels).is_empty()


func test_a_level_under_way_is_there_the_next_time() -> void:
	var level_progress := LevelProgress.new()
	level_progress.shots = 2
	_progress.course_level_progressed(JOURNEY, _course.first(), level_progress)

	assert_int(Progress.new(FOLDER).of_course(JOURNEY).current().shots).is_equal(2)


func test_each_course_has_its_own_progress() -> void:
	_end_the_first(true)

	assert_object(_progress.of_course(&"another").current()).is_null()


func test_a_failed_level_was_played_and_has_no_result() -> void:
	_end_the_first(false)

	assert_array(Progress.new(FOLDER).of_level(STAIR).best).is_empty()


func test_what_is_unlocked_and_the_results_outlive_the_run() -> void:
	_end_the_first(true)
	_progress.unlock(STAIR)
	_end_the_first(false)

	var record: LevelRecord = Progress.new(FOLDER).of_level(STAIR)
	assert_bool(record.is_unlocked).is_true()
	assert_int(record.best.size()).is_equal(1)


func test_a_course_reset_has_no_run_and_keeps_its_results() -> void:
	_end_the_first(true)

	_progress.course_reset(JOURNEY)

	var again := Progress.new(FOLDER)
	assert_object(again.of_course(JOURNEY).current()).is_null()
	assert_int(again.of_level(STAIR).best.size()).is_equal(1)


func test_a_file_that_cannot_be_read_counts_as_no_progress() -> void:
	_put(COURSE_FILE, "not this")
	_put(LEVEL_FILE, "not this")

	await assert_error(_progress.of_course.bind(JOURNEY)).is_push_warning(any())
	assert_object(_progress.of_course(JOURNEY).current()).is_null()
	await assert_error(_progress.of_level.bind(STAIR)).is_push_warning(any())


func test_a_file_that_cannot_be_read_is_set_aside_for_the_new_one() -> void:
	_put(COURSE_FILE, "not this")

	await assert_error(_end_the_first.bind(true)).is_push_warning(any())

	var aside: String = COURSE_FILE + FileLibrary.SET_ASIDE
	assert_str(FileAccess.get_file_as_string(aside)).is_equal("not this")
	assert_object(Progress.new(FOLDER).of_course(JOURNEY).current()).is_not_null()


func test_a_reset_sets_aside_a_file_that_cannot_be_read_too() -> void:
	_put(COURSE_FILE, "not this")

	await assert_error(_progress.course_reset.bind(JOURNEY)).is_push_warning(any())

	var aside: String = COURSE_FILE + FileLibrary.SET_ASIDE
	assert_str(FileAccess.get_file_as_string(aside)).is_equal("not this")


func test_a_file_that_cannot_be_set_aside_is_never_written_over() -> void:
	_put(COURSE_FILE, "not this")
	# A folder where the file would be set aside.
	DirAccess.make_dir_recursive_absolute(COURSE_FILE + FileLibrary.SET_ASIDE)

	await assert_error(_end_the_first.bind(true)).is_push_error(any())
	await assert_error(_end_the_first.bind(true)).is_push_error(any())

	assert_str(FileAccess.get_file_as_string(COURSE_FILE)).is_equal("not this")


func test_a_result_is_kept_even_when_the_run_cannot_be_saved() -> void:
	# A folder where the file of the run would be.
	DirAccess.make_dir_recursive_absolute(COURSE_FILE)

	await assert_error(_end_the_first.bind(true)).is_push_error(any())

	assert_int(Progress.new(FOLDER).of_level(STAIR).best.size()).is_equal(1)


func _end_the_first(is_completed: bool) -> void:
	var result := LevelResult.new(3, 20.0, is_completed)
	_progress.course_level_ended(JOURNEY, _course, _course.first(), result)


func _put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
