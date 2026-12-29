extends GdUnitTestSuite
## The courses that ship with the game: every file reads, has a level to start at, and names only
## levels that are there. CRS-01, CRS-04.

const DIRECTORY: String = "res://resources/core/courses"


func test_every_course_of_the_game_can_be_played() -> void:
	var levels: Array[StringName] = LevelLibrary.new().ids()
	var files: PackedStringArray = DirAccess.get_files_at(DIRECTORY)

	assert_array(files).is_not_empty()
	for file: String in files:
		var parsed: Parsed = Course.store.load_from(DIRECTORY.path_join(file))
		assert_str(parsed.error).override_failure_message(file).is_empty()
		if parsed.value == null:
			continue
		var course: Course = parsed.value
		assert_object(course.first()).override_failure_message(file).is_not_null()
		for course_level: CourseLevel in course.levels:
			assert_array(levels).contains([course_level.level])
