extends GdUnitTestSuite
## BiomeStore: a biome is saved to a file and loaded from it, and one that could not be read
## back is not saved. What any store does with a file is tested with FileStore.

const SAVED: String = "user://test_biome_store/saved.json"


func after_test() -> void:
	DirAccess.remove_absolute(SAVED)
	DirAccess.remove_absolute(SAVED.get_base_dir())


func test_a_biome_is_saved_to_a_file_and_loaded_from_it() -> void:
	var biome: BiomeConfig = BiomeConfig.store.read('{"version": 1}').value
	biome.sky.center_color = Color("#123456")

	assert_int(BiomeConfig.store.save_to(biome, SAVED)).is_equal(OK)

	var read: BiomeConfig = BiomeConfig.store.load_from(SAVED).value
	assert_that(read.sky.center_color).is_equal(Color("#123456"))


func test_a_biome_that_could_not_be_read_back_is_not_saved() -> void:
	var biome := BiomeConfig.new()
	biome.resource_name = "a".repeat(BiomeFormat.MAX_NAME_LENGTH + 1)

	assert_int(BiomeConfig.store.save_to(biome, SAVED)).is_equal(ERR_INVALID_DATA)

	assert_bool(FileAccess.file_exists(SAVED)).is_false()
