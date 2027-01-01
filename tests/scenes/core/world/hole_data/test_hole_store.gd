extends GdUnitTestSuite
## HoleStore: a hole is saved to a file and loaded from it, and one that could not be read
## back is not saved. What any store does with a file is tested with TextStore.

const SAVED: String = "user://test_hole_store/hole.json"


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVED))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVED.get_base_dir()))


func test_a_hole_is_saved_to_a_file_and_loaded_from_it() -> void:
	assert_int(HoleData.store.save_to(_sample(), SAVED)).is_equal(OK)

	var parsed: Parsed = HoleData.store.load_from(SAVED)

	assert_str(parsed.error).is_empty()
	var hole: HoleData = parsed.value
	assert_str(hole.name).is_equal("First steps")
	assert_bool(hole.tile_at(0, Vector2i(1, 0)).equals(HoleTile.new(&"floor"))).is_true()


func test_a_hole_that_could_not_be_read_back_is_not_saved() -> void:
	var hole: HoleData = _sample()
	hole.set_tile(0, Vector2i(HoleFormat.MAX_COORDINATE + 1, 0), HoleTile.new(&"floor"))

	assert_int(HoleData.store.save_to(hole, SAVED)).is_equal(ERR_INVALID_DATA)

	assert_bool(FileAccess.file_exists(SAVED)).is_false()


func test_what_is_not_a_hole_is_not_saved() -> void:
	assert_int(HoleData.store.save_to(BiomeConfig.new(), SAVED)).is_equal(ERR_INVALID_DATA)

	assert_bool(FileAccess.file_exists(SAVED)).is_false()


func _sample() -> HoleData:
	var hole := HoleData.new()
	hole.name = "First steps"
	hole.set_tile(0, Vector2i(1, 0), HoleTile.new(&"floor"))
	return hole
