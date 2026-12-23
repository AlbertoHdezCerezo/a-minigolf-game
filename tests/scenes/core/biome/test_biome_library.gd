extends GdUnitTestSuite
## BiomeLibrary: it lists the biome files by id, a saved biome takes the place of a shipped
## one with the same id, and the five biomes that ship with the game load with every colour.

const SHIPPED: String = "user://test_biome_library/shipped"
const SAVED: String = "user://test_biome_library/saved"
const SHIPPED_IDS: Array[StringName] = [
	&"coral_cliff", &"ember_canyon", &"garden_at_dusk", &"moon_harbour", &"rose_terrace"
]

var _library: BiomeLibrary


func before_test() -> void:
	_library = BiomeLibrary.new(PackedStringArray([SHIPPED, SAVED]))
	DirAccess.make_dir_recursive_absolute(SHIPPED)
	DirAccess.make_dir_recursive_absolute(SAVED)


func after_test() -> void:
	for folder: String in [SHIPPED, SAVED]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(SHIPPED.get_base_dir())


func test_the_game_ships_with_the_five_biomes() -> void:
	var shipped := BiomeLibrary.new(PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY]))

	assert_array(shipped.ids()).is_equal(SHIPPED_IDS)
	assert_bool(SHIPPED_IDS.has(BiomeLibrary.DEFAULT)).is_true()


func test_every_shipped_biome_loads_and_is_written_as_the_library_would_write_it() -> void:
	var shipped := BiomeLibrary.new(PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY]))

	for id: StringName in SHIPPED_IDS:
		var file: BiomeFile = shipped.read(id)
		assert_str(file.error).override_failure_message("%s: %s" % [id, file.error]).is_empty()
		# Every setting is in the file, in the library's own words: nothing falls back to a
		# default without being seen.
		var text: String = FileAccess.get_file_as_string(shipped.path_of(id))
		assert_str(BiomeFile.to_text(file.biome)).is_equal(text)


func test_biomes_are_listed_by_id_in_alphabetical_order() -> void:
	_write(SHIPPED, "moon")
	_write(SHIPPED, "ember")
	_write(SAVED, "mine")
	_write(SAVED, "notes.txt")

	assert_array(_library.ids()).is_equal([&"ember", &"mine", &"moon"])


func test_a_saved_biome_takes_the_place_of_a_shipped_one() -> void:
	_write(SHIPPED, "moon")
	var mine := BiomeConfig.new()
	mine.resource_name = "My moon"

	assert_int(_library.save(&"moon", mine)).is_equal(OK)

	assert_array(_library.ids()).is_equal([&"moon"])
	assert_str(_library.path_of(&"moon")).starts_with(SAVED)
	assert_str(_library.read(&"moon").biome.resource_name).is_equal("My moon")


func test_only_a_saved_biome_can_be_deleted() -> void:
	_write(SHIPPED, "moon")
	_library.save(&"mine", BiomeConfig.new())

	assert_bool(_library.is_saved(&"mine")).is_true()
	assert_bool(_library.is_saved(&"moon")).is_false()
	assert_bool(_library.is_saved(&"nowhere")).is_false()
	assert_int(_library.delete(&"moon")).is_equal(ERR_UNAUTHORIZED)
	assert_int(_library.delete(&"nowhere")).is_equal(ERR_UNAUTHORIZED)
	assert_int(_library.delete(&"mine")).is_equal(OK)

	assert_array(_library.ids()).is_equal([&"moon"])


func test_a_biome_has_a_name_to_read_and_a_new_one_gets_a_free_id() -> void:
	var named := BiomeConfig.new()
	named.resource_name = "My moon"
	_library.save(&"custom", named)
	_library.save(&"custom_2", BiomeConfig.new())

	assert_str(_library.name_of(&"custom")).is_equal("My moon")
	assert_str(_library.name_of(&"custom_2")).is_equal("Custom 2")
	assert_str(_library.name_of(&"nowhere")).is_equal("Nowhere")
	assert_str(_library.free_id(&"custom")).is_equal("custom_3")
	assert_str(_library.free_id(&"fresh")).is_equal("fresh")


func test_a_biome_that_is_not_there_has_no_path() -> void:
	assert_str(_library.path_of(&"nowhere")).is_empty()
	assert_object(_library.read(&"nowhere").biome).is_null()


func test_an_id_is_lower_case_letters_digits_and_underscores() -> void:
	assert_bool(BiomeLibrary.is_id("rose_terrace_2")).is_true()
	assert_bool(BiomeLibrary.is_id("Rose")).is_false()
	assert_bool(BiomeLibrary.is_id("../rose")).is_false()
	assert_bool(BiomeLibrary.is_id("rose\n")).is_false()
	assert_bool(BiomeLibrary.is_id("")).is_false()
	assert_int(_library.save(&"../rose", BiomeConfig.new())).is_equal(ERR_INVALID_PARAMETER)


func _write(folder: String, file_name: String) -> void:
	var path: String = folder.path_join(file_name)
	if file_name.get_extension().is_empty():
		path += "." + BiomeLibrary.EXTENSION
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version": 1}')
	file.close()
