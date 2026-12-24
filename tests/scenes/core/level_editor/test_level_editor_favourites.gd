extends GdUnitTestSuite
## LevelEditorFavourites: the starred tiles are kept in a file between sessions, and a
## person without one starts from the tiles every hole needs.

const DIRECTORY: String = "user://test_level_editor_favourites"
const PATH: String = DIRECTORY + "/favourite_tiles.json"
const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

var _favourites: LevelEditorFavourites


func before_test() -> void:
	_favourites = LevelEditorFavourites.new(PATH)


func after_test() -> void:
	if DirAccess.dir_exists_absolute(DIRECTORY):
		for file: String in DirAccess.get_files_at(DIRECTORY):
			DirAccess.remove_absolute(DIRECTORY.path_join(file))
		DirAccess.remove_absolute(DIRECTORY)


func test_without_a_file_the_favourites_are_the_tiles_every_hole_needs() -> void:
	for id: StringName in LevelEditorFavourites.STARTING:
		assert_bool(_favourites.has(id)).is_true()
	assert_bool(_favourites.has(&"gate")).is_false()
	assert_bool(FileAccess.file_exists(PATH)).is_false()


func test_a_star_makes_a_tile_a_favourite_and_another_takes_it_back() -> void:
	assert_int(_favourites.toggle(&"gate")).is_equal(OK)
	assert_bool(_favourites.has(&"gate")).is_true()

	assert_int(_favourites.toggle(&"gate")).is_equal(OK)
	assert_bool(_favourites.has(&"gate")).is_false()


func test_the_favourites_are_still_there_the_next_time() -> void:
	_favourites.toggle(&"gate")
	_favourites.toggle(&"floor")

	var next_time := LevelEditorFavourites.new(PATH)

	assert_bool(next_time.has(&"gate")).is_true()
	assert_bool(next_time.has(&"floor")).is_false()
	assert_bool(next_time.has(&"cup")).is_true()


func test_the_favourites_among_some_tiles_keep_the_order_of_the_tiles() -> void:
	_favourites.toggle(&"bumper_post")
	_favourites.toggle(&"tee")

	var ids: Array = _favourites.among(TILESET.tiles).map(
		func(tile: CourseTile) -> StringName: return tile.id
	)

	assert_array(ids).is_equal([&"floor", &"cup", &"ramp_1", &"bumper_post"])


func test_a_file_that_is_not_a_list_of_tiles_is_left_for_the_starting_ones() -> void:
	DirAccess.make_dir_recursive_absolute(DIRECTORY)
	FileAccess.open(PATH, FileAccess.WRITE).store_string("not a list")

	assert_bool(_favourites.has(&"tee")).is_true()


func test_only_names_a_tile_can_have_are_read_from_the_file() -> void:
	DirAccess.make_dir_recursive_absolute(DIRECTORY)
	FileAccess.open(PATH, FileAccess.WRITE).store_string(
		JSON.stringify({"tiles": ["ramp_1", "../floor", "Not A Tile", 7]})
	)

	assert_bool(_favourites.has(&"ramp_1")).is_true()
	assert_bool(_favourites.has(&"../floor")).is_false()
	assert_bool(_favourites.has(&"Not A Tile")).is_false()


func test_a_file_too_large_to_be_the_editors_is_left_for_the_starting_ones() -> void:
	DirAccess.make_dir_recursive_absolute(DIRECTORY)
	var names: Array[String] = []
	names.resize(LevelEditorFavourites.MAX_BYTES / 4)
	names.fill("ramp_2")
	FileAccess.open(PATH, FileAccess.WRITE).store_string(JSON.stringify({"tiles": names}))

	assert_bool(_favourites.has(&"ramp_2")).is_false()
	assert_bool(_favourites.has(&"tee")).is_true()


func test_the_file_says_its_version_and_one_of_a_later_version_is_not_read() -> void:
	_favourites.toggle(&"bumper_post")
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	assert_that(kept["version"]).is_equal(float(LevelEditorFavourites.VERSION))

	FileAccess.open(PATH, FileAccess.WRITE).store_string(
		JSON.stringify({"version": 2, "tiles": ["bumper_post"]})
	)

	assert_bool(LevelEditorFavourites.new(PATH).has(&"bumper_post")).is_false()
	assert_bool(LevelEditorFavourites.new(PATH).has(&"tee")).is_true()


func test_nobody_having_a_favourite_is_kept_too() -> void:
	for id: StringName in LevelEditorFavourites.STARTING:
		_favourites.toggle(id)

	assert_array(LevelEditorFavourites.new(PATH).among(TILESET.tiles)).is_empty()
