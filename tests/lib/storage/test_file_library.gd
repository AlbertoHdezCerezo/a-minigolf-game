extends GdUnitTestSuite
## FileLibrary: it lists files by id, a saved file takes the place of a shipped one with the
## same id, only a saved file can be deleted, and a new file gets an id no file has.

const SHIPPED: String = "user://test_file_library/shipped"
const SAVED: String = "user://test_file_library/saved"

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
		FileStore.new(Words.new(), MAX_BYTES), PackedStringArray([SHIPPED, SAVED])
	)
	DirAccess.make_dir_recursive_absolute(SHIPPED)
	DirAccess.make_dir_recursive_absolute(SAVED)


func after_test() -> void:
	for folder: String in [SHIPPED, SAVED]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(SHIPPED.get_base_dir())


func test_files_are_listed_by_id_in_alphabetical_order() -> void:
	_put(SHIPPED, "beta.json")
	_put(SAVED, "alpha.json")
	_put(SHIPPED, "notes.txt")
	_put(SHIPPED, "Not An Id.json")

	assert_array(_library.ids()).is_equal([&"alpha", &"beta"])


func test_a_saved_file_takes_the_place_of_a_shipped_one() -> void:
	_put(SHIPPED, "beta.json")
	assert_bool(_library.is_saved(&"beta")).is_false()

	_put(SAVED, "beta.json")

	assert_array(_library.ids()).is_equal([&"beta"])
	assert_str(_library.path_of(&"beta")).is_equal(SAVED.path_join("beta.json"))
	assert_bool(_library.is_saved(&"beta")).is_true()


func test_only_a_saved_file_can_be_deleted() -> void:
	_put(SHIPPED, "beta.json")
	_put(SAVED, "alpha.json")

	assert_int(_library.delete(&"beta")).is_equal(ERR_DOES_NOT_EXIST)
	assert_int(_library.delete(&"alpha")).is_equal(OK)

	assert_array(_library.ids()).is_equal([&"beta"])


func test_only_a_saved_file_has_the_time_it_was_saved_at() -> void:
	_put(SHIPPED, "beta.json")
	var before: int = floori(Time.get_unix_time_from_system())
	_put(SAVED, "alpha.json")

	assert_int(_library.saved_at(&"alpha")).is_between(before - 1, before + 60)
	assert_int(_library.saved_at(&"beta")).is_equal(0)
	assert_int(_library.saved_at(&"nothing")).is_equal(0)


func test_a_new_file_gets_an_id_made_from_its_name_that_no_file_has() -> void:
	_put(SHIPPED, "custom.json")
	_put(SAVED, "custom_2.json")

	assert_str(_library.free_id("Custom")).is_equal("custom_3")
	assert_str(_library.free_id("Lilac dawn")).is_equal("lilac_dawn")
	assert_str(_library.free_id("Lilac dawn", [&"lilac_dawn"])).is_equal("lilac_dawn_2")
	assert_str(_library.free_id("!!")).is_equal(FileLibrary.PLAIN_ID)


func test_what_is_named_again_keeps_its_id_while_the_name_still_gives_it() -> void:
	_put(SHIPPED, "custom.json")
	_put(SAVED, "custom_2.json")

	assert_str(_library.free_id("Custom", [], &"custom_2")).is_equal("custom_2")
	assert_str(_library.free_id("Lilac", [], &"custom_2")).is_equal("lilac")


func test_a_value_is_saved_in_the_last_folder_and_read_back_by_its_id() -> void:
	assert_int(_library.save(&"mine", "words")).is_equal(OK)

	assert_str(_library.path_of(&"mine")).is_equal(SAVED.path_join("mine.json"))
	assert_str(_library.read(&"mine").value).is_equal("words")


func test_nothing_is_saved_under_a_name_that_is_not_an_id() -> void:
	assert_int(_library.save(&"../mine", "words")).is_equal(ERR_INVALID_PARAMETER)


func test_a_file_set_aside_leaves_its_id_free_and_is_kept_whole() -> void:
	_library.save(&"notes", "first")
	assert_int(_library.set_aside(&"notes")).is_equal(OK)
	_library.save(&"notes", "second")
	assert_int(_library.set_aside(&"notes")).is_equal(OK)

	assert_bool(_library.is_saved(&"notes")).is_false()
	assert_array(_library.ids()).is_empty()
	var first: String = SAVED.path_join("notes.json" + FileLibrary.SET_ASIDE)
	assert_str(FileAccess.get_file_as_string(first)).is_equal("first")
	assert_str(FileAccess.get_file_as_string(first + "2")).is_equal("second")


func test_a_file_that_is_not_there_cannot_be_set_aside() -> void:
	assert_int(_library.set_aside(&"notes")).is_equal(ERR_DOES_NOT_EXIST)


func test_a_file_that_is_not_there_has_no_path() -> void:
	assert_str(_library.path_of(&"nothing")).is_empty()
	assert_str(_library.path_of(&"../beta")).is_empty()


func test_there_is_one_when_a_folder_has_its_file() -> void:
	_put(SHIPPED, "beta.json")

	assert_bool(_library.has(&"beta")).is_true()
	assert_bool(_library.has(&"alpha")).is_false()


func test_a_copy_is_called_after_the_original_and_is_not_saved() -> void:
	var hole := HoleData.new()
	hole.name = " Moon Pond "
	hole.ground_depth = 3

	var copy: HoleData = _library.copy_of(hole, "Copy of {name}", "Untitled")

	assert_str(copy.name).is_equal("Copy of Moon Pond")
	assert_int(copy.ground_depth).is_equal(3)
	assert_str(hole.name).is_equal(" Moon Pond ")
	assert_array(_library.ids()).is_empty()


func test_the_copy_of_a_resource_is_called_after_it_too() -> void:
	var palette := ColourPalette.new()
	palette.resource_name = "Dusk"

	var copy: ColourPalette = _library.copy_of(palette, "{name} copy", "Untitled")

	assert_str(copy.resource_name).is_equal("Dusk copy")


func test_the_copy_of_one_with_no_name_is_called_as_told() -> void:
	var hole := HoleData.new()
	hole.name = "  "

	var copy: HoleData = _library.copy_of(hole, "{name} copy", "Untitled")

	assert_str(copy.name).is_equal("Untitled")


func test_a_long_name_is_cut_and_not_what_says_it_is_a_copy() -> void:
	var hole := HoleData.new()
	hole.name = "a".repeat(TextFormat.MAX_NAME_LENGTH)

	var copy: HoleData = _library.copy_of(hole, "{name} copy", "Untitled")

	assert_str(copy.name).ends_with("a copy")
	assert_int(copy.name.length()).is_equal(TextFormat.MAX_NAME_LENGTH)


func _put(folder: String, file_name: String) -> void:
	var file: FileAccess = FileAccess.open(folder.path_join(file_name), FileAccess.WRITE)
	file.store_string("{}")
	file.close()
