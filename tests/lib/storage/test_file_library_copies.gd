extends GdUnitTestSuite
## FileLibrary: a copy is called after the original, to work on or saved at once under an id
## of its own.

const SHIPPED: String = "user://test_file_library_copies/shipped"
const SAVED: String = "user://test_file_library_copies/saved"

var _library: HoleLibrary


func before_test() -> void:
	var canal := HoleData.new()
	canal.name = "Canal"
	HoleLibrary.new(PackedStringArray([SHIPPED])).save(&"canal", canal)
	_library = HoleLibrary.new(PackedStringArray([SHIPPED, SAVED]))


func after_test() -> void:
	for folder: String in [SHIPPED, SAVED]:
		if DirAccess.dir_exists_absolute(folder):
			for file: String in DirAccess.get_files_at(folder):
				DirAccess.remove_absolute(folder.path_join(file))
			DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(SHIPPED.get_base_dir())


func test_a_copy_is_called_after_the_original_and_is_not_saved() -> void:
	var hole := HoleData.new()
	hole.name = " Moon Pond "
	hole.ground_depth = 3

	var copy: HoleData = _library.copy_of(hole, "Copy of {name}", "Untitled")

	assert_str(copy.name).is_equal("Copy of Moon Pond")
	assert_int(copy.ground_depth).is_equal(3)
	assert_str(hole.name).is_equal(" Moon Pond ")
	assert_array(_library.ids()).is_equal([&"canal"])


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


func test_a_duplicate_is_saved_beside_the_original_under_an_id_of_its_own() -> void:
	assert_int(_library.duplicate(&"canal", "{name} copy", "Untitled")).is_equal(OK)
	assert_int(_library.duplicate(&"canal", "{name} copy", "Untitled")).is_equal(OK)

	assert_array(_library.ids()).is_equal([&"canal", &"canal_copy", &"canal_copy_2"])
	var copy: HoleData = _library.read(&"canal_copy").value
	assert_str(copy.name).is_equal("Canal copy")
	assert_bool(_library.is_saved(&"canal")).is_false()


func test_what_cannot_be_read_is_not_duplicated() -> void:
	assert_int(_library.duplicate(&"nothing", "{name} copy", "")).is_equal(ERR_FILE_CANT_READ)
