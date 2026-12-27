extends GdUnitTestSuite
## Level and its biome file: the hole shows the biome file it names and is never left with
## no biome, whether the file is missing or is not a biome. ARC-04, LVL-01.

const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")

var _level: Level


func before_test() -> void:
	_level = _open(LEVEL_SCENE.instantiate() as Level)


func test_the_hole_shows_the_biome_file_it_names() -> void:
	var terrace: BiomeConfig = BiomeLibrary.new().read(&"rose_terrace").value

	assert_str(_level.biome.resource_name).is_equal(terrace.resource_name)
	assert_that(_level.biome.palette.flag_color).is_equal(terrace.palette.flag_color)


func test_a_biome_that_is_not_there_shows_the_default_one() -> void:
	var default_biome: BiomeConfig = BiomeLibrary.new().read(BiomeLibrary.DEFAULT).value
	_level.show_biome(&"garden_at_dusk")

	_level.show_biome(&"nowhere")

	assert_str(_level.biome.resource_name).is_equal(default_biome.resource_name)


func test_a_saved_biome_that_is_broken_shows_the_default_one_when_none_is_shown() -> void:
	var default_biome: BiomeConfig = BiomeLibrary.new().read(BiomeLibrary.DEFAULT).value
	var path: String = BiomeLibrary.SAVED_DIRECTORY.path_join("broken_for_a_test.json")
	DirAccess.make_dir_recursive_absolute(BiomeLibrary.SAVED_DIRECTORY)
	FileAccess.open(path, FileAccess.WRITE).store_string("not a biome")
	_level.biome = null

	_level.show_biome(&"broken_for_a_test")
	DirAccess.remove_absolute(path)

	assert_str(_level.biome.resource_name).is_equal(default_biome.resource_name)


func _open(level: Level) -> Level:
	add_child(level)
	auto_free(level)
	level.open_file("res://resources/core/levels/tower_stair.json")
	return level
