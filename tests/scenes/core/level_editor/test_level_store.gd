extends GdUnitTestSuite
## LevelStore: a level is saved in a file named after it, in the store's folder, whether or
## not it can be played.

const DIRECTORY: String = "user://test_level_store"
const SHIPPED: String = "res://resources/core/levels"

var _store: LevelStore


func before_test() -> void:
	_store = LevelStore.new(DIRECTORY, SHIPPED)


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


func test_the_persons_levels_are_listed_first_and_by_name_then_the_shipped_ones() -> void:
	_store.save(_level("Windmill"))
	_store.save(_level("bridge"))
	FileAccess.open(DIRECTORY + "/notes.txt", FileAccess.WRITE).store_string("not a level")
	FileAccess.open(DIRECTORY + "/broken.json", FileAccess.WRITE).store_string("{")

	var entries: Array[LevelStore.Entry] = _store.list()

	assert_array(_names(entries)).is_equal(["bridge", "Windmill", "First tiles"])
	assert_bool(entries[0].is_shipped).is_false()
	assert_str(entries[0].path).is_equal(DIRECTORY + "/bridge.json")
	assert_bool(entries[0].saved_at > 0).is_true()
	assert_bool(entries[2].is_shipped).is_true()


func test_a_saved_copy_of_a_shipped_level_is_listed_in_its_place() -> void:
	_store.save(_level("First tiles"))

	var entries: Array[LevelStore.Entry] = _store.list()

	assert_array(_names(entries)).is_equal(["First tiles"])
	assert_bool(entries[0].is_shipped).is_false()
	assert_str(_store.own_copy_of(SHIPPED + "/first_tiles.json")).is_equal(
		DIRECTORY + "/first_tiles.json"
	)
	assert_str(_store.own_copy_of(SHIPPED + "/other.json")).is_equal(SHIPPED + "/other.json")


func test_a_copy_gets_a_name_of_its_own() -> void:
	_store.save(_level("Bridge"))

	var first: LevelData = _store.duplicate(_store.path_of("Bridge"))
	var second: LevelData = _store.duplicate(_store.path_of("Bridge"))

	assert_str(first.name).is_equal("Bridge copy")
	assert_str(second.name).is_equal("Bridge copy 2")
	assert_str(first.tile_at(0, Vector2i(2, 1)).tile).is_equal("tee")
	assert_bool(FileAccess.file_exists(DIRECTORY + "/bridge_copy_2.json")).is_true()
	assert_object(_store.duplicate(DIRECTORY + "/nothing.json")).is_null()
	assert_str(_store.free_name()).is_equal("New level")


func test_the_file_of_another_level_is_never_written_over() -> void:
	_store.save(_level("Bridge"))
	var other: LevelData = _level("bridge!")

	assert_int(_store.save(other)).is_equal(ERR_ALREADY_EXISTS)
	assert_int(_store.save(other, DIRECTORY + "/windmill.json")).is_equal(ERR_ALREADY_EXISTS)

	assert_str(LevelFile.read(DIRECTORY + "/bridge.json").level.name).is_equal("Bridge")
	assert_int(_store.save(other, DIRECTORY + "/bridge.json")).is_equal(OK)
	assert_str(LevelStore.reason_of(ERR_ALREADY_EXISTS)).is_equal("another level has this name")


func test_a_long_name_is_copied_under_names_that_fit_and_differ() -> void:
	var long_name: String = "a".repeat(LevelFile.MAX_NAME_LENGTH)
	_store.save(_level(long_name))

	var first: LevelData = _store.duplicate(_store.path_of(long_name))
	var second: LevelData = _store.duplicate(_store.path_of(long_name))

	assert_object(first).is_not_null()
	assert_object(second).is_not_null()
	assert_str(first.name).ends_with(" copy")
	assert_str(second.name).ends_with(" copy 2")
	assert_int(second.name.length()).is_less_equal(LevelFile.MAX_NAME_LENGTH)
	assert_int(_store.list().size()).is_greater_equal(3)


func test_a_free_name_leads_to_no_file_even_one_that_is_not_a_level() -> void:
	DirAccess.make_dir_recursive_absolute(DIRECTORY)
	var broken: FileAccess = FileAccess.open(DIRECTORY + "/new_level.json", FileAccess.WRITE)
	broken.store_string("not a level")
	broken.close()

	assert_str(_store.free_name()).is_equal("New level 2")


func test_only_the_persons_own_levels_can_be_deleted() -> void:
	_store.save(_level("Bridge"))

	assert_int(_store.delete(SHIPPED + "/first_tiles.json")).is_equal(ERR_UNAUTHORIZED)
	assert_int(_store.delete(DIRECTORY + "/../levels/bridge.json")).is_equal(ERR_UNAUTHORIZED)
	assert_int(_store.delete(DIRECTORY + "/notes.txt")).is_equal(ERR_UNAUTHORIZED)
	assert_int(_store.delete(_store.path_of("Bridge"))).is_equal(OK)

	assert_bool(FileAccess.file_exists(DIRECTORY + "/bridge.json")).is_false()
	assert_bool(FileAccess.file_exists(SHIPPED + "/first_tiles.json")).is_true()


func _level(level_name: String) -> LevelData:
	var level := LevelData.new()
	level.name = level_name
	level.set_tile(0, Vector2i(2, 1), LevelTile.new(&"tee"))
	return level


func _names(entries: Array[LevelStore.Entry]) -> Array[String]:
	var names: Array[String] = []
	for entry: LevelStore.Entry in entries:
		names.append(entry.level.name)
	return names
