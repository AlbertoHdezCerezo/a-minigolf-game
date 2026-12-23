extends GdUnitTestSuite
## LevelStore: a level is saved in a file named after it, in the store's folder, whether or
## not it can be played.

const DIRECTORY: String = "user://test_level_store"

var _store: LevelStore


func before_test() -> void:
	_store = LevelStore.new(DIRECTORY)


func after_test() -> void:
	if DirAccess.dir_exists_absolute(DIRECTORY):
		for file: String in DirAccess.get_files_at(DIRECTORY):
			DirAccess.remove_absolute(DIRECTORY.path_join(file))
		DirAccess.remove_absolute(DIRECTORY)


func test_a_file_is_named_after_its_level(
	level_name: String,
	file_name: String,
	_test_parameters := [
		["First tiles", "first_tiles"],
		["  Hole #3: the  Bridge! ", "hole_3_the_bridge"],
		["../../etc/passwd", "etc_passwd"],
		["", "untitled"],
		["???", "untitled"],
	]
) -> void:
	assert_str(LevelStore.file_name_of(level_name)).is_equal(file_name)


func test_a_very_long_name_gives_a_file_name_of_limited_length() -> void:
	assert_int(LevelStore.file_name_of("a".repeat(500)).length()).is_equal(
		LevelStore.MAX_FILE_NAME_LENGTH
	)


func test_a_level_is_saved_in_its_file_and_reads_back() -> void:
	var level := LevelData.new()
	level.name = "A bridge"
	level.set_tile(0, Vector2i(2, 1), LevelTile.new(&"tee", 1, GridSide.WEST))

	assert_int(_store.save(level)).is_equal(OK)

	assert_str(_store.path_of("A bridge")).is_equal(DIRECTORY + "/a_bridge.json")
	var read: LevelFile = LevelFile.read(_store.path_of("A bridge"))
	assert_str(read.level.name).is_equal("A bridge")
	assert_bool(read.level.tile_at(0, Vector2i(2, 1)).equals(LevelTile.new(&"tee", 1, 8))).is_true()


func test_a_level_that_can_not_be_played_is_saved_all_the_same() -> void:
	var level := LevelData.new()
	level.name = "Empty"

	assert_int(_store.save(level)).is_equal(OK)
	assert_bool(FileAccess.file_exists(_store.path_of("Empty"))).is_true()
