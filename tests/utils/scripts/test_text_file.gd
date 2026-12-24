extends GdUnitTestSuite
## TextFile: a text written beside the old file, which it then replaces.

const DIRECTORY: String = "user://test_text_file"
const PATH: String = DIRECTORY + "/deep/note.txt"


func after_test() -> void:
	DirAccess.remove_absolute(PATH)
	DirAccess.remove_absolute(DIRECTORY + "/deep")
	DirAccess.remove_absolute(DIRECTORY)


func test_it_writes_the_text_in_a_folder_it_makes() -> void:
	assert_int(TextFile.write(PATH, "first")).is_equal(OK)

	assert_str(FileAccess.get_file_as_string(PATH)).is_equal("first")


func test_a_second_write_takes_the_place_of_the_first_and_leaves_no_draft() -> void:
	TextFile.write(PATH, "first")

	assert_int(TextFile.write(PATH, "second")).is_equal(OK)

	assert_str(FileAccess.get_file_as_string(PATH)).is_equal("second")
	assert_bool(FileAccess.file_exists(PATH + TextFile.DRAFT_SUFFIX)).is_false()


func test_a_write_that_cannot_be_made_says_why_and_leaves_the_old_file() -> void:
	TextFile.write(PATH, "first")

	# The file's own path as a folder: nothing can be written under it.
	assert_int(TextFile.write(PATH + "/inside.txt", "second")).is_not_equal(OK)

	assert_str(FileAccess.get_file_as_string(PATH)).is_equal("first")
