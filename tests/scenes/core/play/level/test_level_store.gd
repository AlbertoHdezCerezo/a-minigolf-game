extends GdUnitTestSuite
## LevelStore: a level is saved to a file and loaded from it, and one that could not be read
## back is not saved. What any store does with a file is tested with FileStore. LVL-07.

const SAVED: String = "user://test_level_store/level.json"


func after_test() -> void:
	DirAccess.remove_absolute(SAVED)
	DirAccess.remove_absolute(SAVED.get_base_dir())


func test_a_level_is_saved_to_a_file_and_loaded_from_it() -> void:
	var level := Level.new()
	level.name = "Stair"
	level.hole = &"tower_stair"

	assert_int(Level.store.save_to(level, SAVED)).is_equal(OK)

	var parsed: Parsed = Level.store.load_from(SAVED)
	assert_str(parsed.error).is_empty()
	var loaded: Level = parsed.value
	assert_str(loaded.name).is_equal("Stair")
	assert_str(loaded.hole).is_equal("tower_stair")


func test_a_level_without_a_hole_is_not_saved() -> void:
	assert_int(Level.store.save_to(Level.new(), SAVED)).is_equal(ERR_INVALID_DATA)

	assert_bool(FileAccess.file_exists(SAVED)).is_false()
