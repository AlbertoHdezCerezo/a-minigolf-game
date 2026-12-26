extends GdUnitTestSuite
## LevelStore: a level is saved to a file and loaded from it, and one that could not be read
## back is not saved. What any store does with a file is tested with FileStore.

const SAVED: String = "user://test_level_store/level.json"


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVED))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVED.get_base_dir()))


func test_a_level_is_saved_to_a_file_and_loaded_from_it() -> void:
	assert_int(LevelData.store.save_to(_sample(), SAVED)).is_equal(OK)

	var parsed: Parsed = LevelData.store.load_from(SAVED)

	assert_str(parsed.error).is_empty()
	var level: LevelData = parsed.value
	assert_str(level.name).is_equal("First steps")
	assert_bool(level.tile_at(0, Vector2i(1, 0)).equals(LevelTile.new(&"floor"))).is_true()


func test_a_level_that_could_not_be_read_back_is_not_saved() -> void:
	var level: LevelData = _sample()
	level.set_tile(0, Vector2i(LevelFormat.MAX_COORDINATE + 1, 0), LevelTile.new(&"floor"))

	assert_int(LevelData.store.save_to(level, SAVED)).is_equal(ERR_INVALID_DATA)

	assert_bool(FileAccess.file_exists(SAVED)).is_false()


func test_what_is_not_a_level_is_not_saved() -> void:
	assert_int(LevelData.store.save_to(BiomeConfig.new(), SAVED)).is_equal(ERR_INVALID_DATA)

	assert_bool(FileAccess.file_exists(SAVED)).is_false()


func _sample() -> LevelData:
	var level := LevelData.new()
	level.name = "First steps"
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	return level
