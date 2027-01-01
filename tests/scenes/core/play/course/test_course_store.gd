extends GdUnitTestSuite
## CourseStore: a course is saved to a file and loaded from it, and one that could not be read
## back is not saved. What any store does with a file is tested with TextStore. CRS-04.

const SAVED: String = "user://test_course_store/course.json"


func after_test() -> void:
	DirAccess.remove_absolute(SAVED)
	DirAccess.remove_absolute(SAVED.get_base_dir())


func test_a_course_is_saved_to_a_file_and_loaded_from_it() -> void:
	var course := Course.new()
	course.name = "Journey"
	course.levels = [CourseLevel.new(&"stair", &"tower_stair")]

	assert_int(Course.store.save_to(course, SAVED)).is_equal(OK)

	var parsed: Parsed = Course.store.load_from(SAVED)
	assert_str(parsed.error).is_empty()
	var loaded: Course = parsed.value
	assert_str(loaded.name).is_equal("Journey")
	assert_str(loaded.first().level).is_equal("tower_stair")


func test_a_course_that_could_not_be_read_back_is_not_saved() -> void:
	var course := Course.new()
	course.levels = [CourseLevel.new(&"last", &"last_light", [CourseTransition.new(&"nowhere")])]

	assert_int(Course.store.save_to(course, SAVED)).is_equal(ERR_INVALID_DATA)

	assert_bool(FileAccess.file_exists(SAVED)).is_false()
