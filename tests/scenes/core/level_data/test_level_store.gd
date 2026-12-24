extends GdUnitTestSuite
## LevelStore: a level is saved to a file and loaded from it; a file that is missing, too
## large or not a level is refused with a message, and a failed save keeps the old file.

const SAVED: String = "user://test_level_store/level.json"


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVED))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVED.get_base_dir()))


func test_a_level_is_saved_to_a_file_and_loaded_from_it() -> void:
	assert_int(LevelStore.save_level(_sample(), SAVED)).is_equal(OK)

	var file: LevelFile = LevelStore.load_level(SAVED)

	assert_str(file.error).is_empty()
	assert_str(file.level.name).is_equal("First steps")
	assert_bool(file.level.tile_at(0, Vector2i(1, 0)).equals(LevelTile.new(&"floor"))).is_true()


func test_saving_again_replaces_the_file() -> void:
	var level: LevelData = _sample()
	LevelStore.save_level(level, SAVED)
	level.name = "Second steps"

	assert_int(LevelStore.save_level(level, SAVED)).is_equal(OK)

	assert_str(LevelStore.load_level(SAVED).level.name).is_equal("Second steps")
	assert_bool(FileAccess.file_exists(SAVED + ".tmp")).is_false()


func test_a_level_that_could_not_be_read_back_is_not_saved() -> void:
	var level: LevelData = _sample()
	level.set_tile(0, Vector2i(LevelFile.MAX_COORDINATE + 1, 0), LevelTile.new(&"floor"))

	assert_int(LevelStore.save_level(level, SAVED)).is_equal(ERR_INVALID_DATA)

	assert_bool(FileAccess.file_exists(SAVED)).is_false()


func test_a_missing_file_is_refused() -> void:
	var file: LevelFile = LevelStore.load_level("user://test_level_store/nothing.json")

	assert_object(file.level).is_null()
	assert_str(file.error).contains("no level file")


func test_a_file_that_is_not_a_level_is_refused_with_the_reason() -> void:
	_store("{")

	var file: LevelFile = LevelStore.load_level(SAVED)

	assert_object(file.level).is_null()
	assert_str(file.error).contains("Not JSON")


func test_a_file_larger_than_the_limit_is_refused() -> void:
	_store(" ".repeat(LevelStore.MAX_FILE_BYTES + 1))

	var file: LevelFile = LevelStore.load_level(SAVED)

	assert_object(file.level).is_null()
	assert_str(file.error).contains("too large")


func _store(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(SAVED.get_base_dir())
	var file: FileAccess = FileAccess.open(SAVED, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _sample() -> LevelData:
	var level := LevelData.new()
	level.name = "First steps"
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	return level
