extends GdUnitTestSuite
## FileStore: a value is saved to a file and loaded from it in the store's format; a file that
## is missing, too large or refused by the format is refused with the reason, and a save that
## fails keeps the old file.

const FOLDER: String = "user://test_file_store"
const SAVED: String = FOLDER + "/words.txt"
const MAX_BYTES: int = 32

var _store: FileStore


## A format for the test: a text of lower-case letters is a value, anything else is refused.
class Words:
	extends TextFormat

	func _parse(text: String) -> Parsed:
		if text != text.to_lower() or text.is_empty():
			return Parsed.refused("Words are lower-case.")
		return Parsed.of(text)

	func _to_text(value: Variant) -> String:
		return str(value) if value is String else ""


func before_test() -> void:
	_store = FileStore.new(Words.new(), MAX_BYTES)


func after_test() -> void:
	if not DirAccess.dir_exists_absolute(FOLDER):
		return
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	DirAccess.remove_absolute(FOLDER)


func test_a_value_is_saved_to_a_file_and_loaded_from_it() -> void:
	assert_int(_store.save_to("hello", SAVED)).is_equal(OK)

	var parsed: Parsed = _store.load_from(SAVED)

	assert_str(parsed.error).is_empty()
	assert_that(parsed.value).is_equal("hello")


func test_saving_again_replaces_the_file_and_leaves_no_draft() -> void:
	_store.save_to("hello", SAVED)

	assert_int(_store.save_to("again", SAVED)).is_equal(OK)

	assert_that(_store.load_from(SAVED).value).is_equal("again")
	assert_array(DirAccess.get_files_at(FOLDER)).contains_exactly(["words.txt"])


func test_a_value_the_format_would_refuse_is_not_saved_and_the_old_file_stays() -> void:
	_store.save_to("hello", SAVED)

	assert_int(_store.save_to("SHOUTED", SAVED)).is_equal(ERR_INVALID_DATA)

	assert_that(_store.load_from(SAVED).value).is_equal("hello")


func test_a_value_of_another_kind_is_not_saved() -> void:
	assert_int(_store.save_to(12, SAVED)).is_equal(ERR_INVALID_DATA)

	assert_bool(FileAccess.file_exists(SAVED)).is_false()


func test_a_missing_file_is_refused() -> void:
	var parsed: Parsed = _store.load_from(FOLDER.path_join("nothing.txt"))

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains("no file")


func test_a_file_that_cannot_be_opened_is_refused_as_such() -> void:
	_write("hello")
	FileAccess.set_unix_permissions(SAVED, 0)

	var parsed: Parsed = _store.load_from(SAVED)

	FileAccess.set_unix_permissions(SAVED, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains("cannot be opened")


func test_a_file_the_format_refuses_is_refused_with_its_reason() -> void:
	_write("SHOUTED")

	var parsed: Parsed = _store.load_from(SAVED)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains("lower-case")


func test_a_file_larger_than_the_limit_is_refused_without_reading_all_of_it() -> void:
	_write("a".repeat(MAX_BYTES * 8))

	assert_int(_store.text_at(SAVED).length()).is_equal(MAX_BYTES + 1)
	assert_str(_store.load_from(SAVED).error).contains("at most")


func test_a_file_as_large_as_the_limit_is_read() -> void:
	_write("a".repeat(MAX_BYTES))

	assert_that(_store.load_from(SAVED).value).is_equal("a".repeat(MAX_BYTES))


func _write(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file: FileAccess = FileAccess.open(SAVED, FileAccess.WRITE)
	file.store_string(text)
	file.close()
