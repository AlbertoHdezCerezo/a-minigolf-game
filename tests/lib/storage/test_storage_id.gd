extends GdUnitTestSuite
## StorageId: an id is lower-case letters, digits and underscores, so it can name a file and
## no other folder.


func test_lower_case_letters_digits_and_underscores_make_an_id() -> void:
	assert_bool(StorageId.is_valid("rose_terrace_2")).is_true()


func test_what_could_name_another_file_is_not_an_id(
	text: String, _test_parameters := [["Rose"], ["../rose"], ["rose\n"], ["rose.json"], [""]]
) -> void:
	assert_bool(StorageId.is_valid(text)).is_false()


func test_an_id_longer_than_the_limit_is_not_an_id() -> void:
	assert_bool(StorageId.is_valid("a".repeat(StorageId.MAX_LENGTH))).is_true()
	assert_bool(StorageId.is_valid("a".repeat(StorageId.MAX_LENGTH + 1))).is_false()
