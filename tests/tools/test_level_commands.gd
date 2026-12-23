extends GdUnitTestSuite
## tools/level_commands.gd: it runs a file of level commands without a window and says with
## its result whether every one of them was done.

const SCRIPT: GDScript = preload("res://tools/level_commands.gd")
const DIRECTORY: String = "user://test_level_commands"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(DIRECTORY)


func after_test() -> void:
	for file: String in DirAccess.get_files_at(DIRECTORY):
		DirAccess.remove_absolute(DIRECTORY.path_join(file))
	DirAccess.remove_absolute(DIRECTORY)


func test_a_file_of_commands_builds_and_saves_a_level() -> void:
	var saved: String = DIRECTORY + "/made.json"
	_write("new Made\nplace tee 0 0\nplace cup 1 0\ncheck\nsave %s\n" % saved)

	var result: int = SCRIPT.call("run_file", DIRECTORY + "/commands.txt")

	assert_int(result).is_equal(0)
	assert_str(LevelFile.read(saved).level.tile_at(0, Vector2i(1, 0)).tile).is_equal("cup")


func test_a_command_that_fails_or_a_file_that_is_not_there_gives_one() -> void:
	_write("new Made\nplace lava 0 0\n")

	assert_int(SCRIPT.call("run_file", DIRECTORY + "/commands.txt")).is_equal(1)
	assert_int(SCRIPT.call("run_file", DIRECTORY + "/nothing.txt")).is_equal(1)


func _write(text: String) -> void:
	FileAccess.open(DIRECTORY + "/commands.txt", FileAccess.WRITE).store_string(text)
