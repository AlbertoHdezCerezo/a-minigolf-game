extends GdUnitTestSuite
## FileLibrary: a saved file that it could not read is never written over. It is set aside before a
## new one takes its place, and only then. SAVE-01, SAVE-04.

const SHIPPED: String = "user://test_file_library_broken/shipped"
const SAVED: String = "user://test_file_library_broken/saved"

## The largest file the test's store reads.
const MAX_BYTES: int = 64

var _library: FileLibrary


## A format for the test: any text is a value.
class Words:
	extends TextFormat

	func _parse(text: String) -> Parsed:
		return Parsed.of(text)

	func _to_text(value: Variant) -> String:
		return str(value) if value is String else ""


func before_test() -> void:
	_library = FileLibrary.new(
		TextStore.new(Words.new(), MAX_BYTES), PackedStringArray([SHIPPED, SAVED])
	)
	DirAccess.make_dir_recursive_absolute(SHIPPED)
	DirAccess.make_dir_recursive_absolute(SAVED)


func after_test() -> void:
	for folder: String in [SHIPPED, SAVED]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(SHIPPED.get_base_dir())


func test_a_saved_file_that_cannot_be_read_is_kept_aside_for_the_new_one() -> void:
	var broken: String = _put_broken("notes.json")
	_library.read(&"notes")

	assert_int(_library.save(&"notes", "new")).is_equal(OK)
	assert_int(_library.save(&"notes", "newer")).is_equal(OK)

	assert_str(_library.read(&"notes").value).is_equal("newer")
	var aside: String = SAVED.path_join("notes.json" + FileLibrary.SET_ASIDE)
	assert_str(FileAccess.get_file_as_string(aside)).is_equal(broken)
	assert_bool(FileAccess.file_exists(aside + "2")).is_false()


func test_a_file_that_cannot_be_set_aside_is_never_written_over() -> void:
	var broken: String = _put_broken("notes.json")
	_library.read(&"notes")
	# A folder in its way.
	var in_the_way: String = SAVED.path_join("notes.json" + FileLibrary.SET_ASIDE)
	DirAccess.make_dir_absolute(in_the_way)

	for attempt: int in 2:
		assert_int(_library.save(&"notes", "new")).is_not_equal(OK)

	assert_str(FileAccess.get_file_as_string(SAVED.path_join("notes.json"))).is_equal(broken)
	DirAccess.remove_absolute(in_the_way)


func test_a_file_repaired_and_read_again_is_written_over() -> void:
	_put_broken("notes.json")
	_library.read(&"notes")
	_write(SAVED.path_join("notes.json"), "repaired")
	_library.read(&"notes")

	assert_int(_library.save(&"notes", "new")).is_equal(OK)

	assert_array(Array(DirAccess.get_files_at(SAVED))).contains_exactly(["notes.json"])


func test_a_file_that_cannot_be_read_and_is_deleted_leaves_room_for_a_new_one() -> void:
	_put_broken("notes.json")
	_library.read(&"notes")
	_library.delete(&"notes")

	assert_int(_library.save(&"notes", "new")).is_equal(OK)
	assert_int(_library.save(&"notes", "newer")).is_equal(OK)

	assert_array(Array(DirAccess.get_files_at(SAVED))).contains_exactly(["notes.json"])


func test_a_file_that_cannot_be_read_and_vanishes_leaves_room_for_a_new_one() -> void:
	_put_broken("notes.json")
	_library.read(&"notes")
	DirAccess.remove_absolute(SAVED.path_join("notes.json"))

	assert_int(_library.save(&"notes", "new")).is_equal(OK)
	assert_int(_library.save(&"notes", "newer")).is_equal(OK)

	assert_array(Array(DirAccess.get_files_at(SAVED))).contains_exactly(["notes.json"])


func test_a_shipped_file_that_cannot_be_read_stays_where_it_is() -> void:
	_write(SHIPPED.path_join("beta.json"), "x".repeat(MAX_BYTES + 1))
	_library.read(&"beta")

	assert_int(_library.save(&"beta", "first")).is_equal(OK)
	assert_int(_library.save(&"beta", "mine")).is_equal(OK)

	assert_array(Array(DirAccess.get_files_at(SAVED))).contains_exactly(["beta.json"])
	assert_bool(_library.is_shipped(&"beta")).is_true()
	assert_str(_library.read(&"beta").value).is_equal("mine")


## Saves a text too large to be read as [param file], and returns it.
func _put_broken(file: String) -> String:
	var text: String = "x".repeat(MAX_BYTES + 1)
	_write(SAVED.path_join(file), text)
	return text


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
