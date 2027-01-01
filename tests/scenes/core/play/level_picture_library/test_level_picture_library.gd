extends GdUnitTestSuite
## LevelPictureLibrary: the id of a picture says what its level looks like, so the one of a level
## that changed is not found any more; a missing one is there empty, to be drawn, the one asked for
## last first; a new one takes the place of the outdated one; and it is saved in the project, or on
## the device once the game is exported. What a file library does is tested with FileLibrary.
## FRONT-07, ARC-35.

const HOLE: StringName = &"tower_stair"
const HOLE_FILE: String = "res://resources/core/holes/tower_stair.json"

var _library: LevelPictureLibrary
var _shipped: String
var _saved: String


func before_test() -> void:
	_shipped = create_temp_dir("shipped")
	_saved = create_temp_dir("saved")
	_library = LevelPictureLibrary.new(_shipped, _saved)
	_library.is_in_project = true
	_library.biomes = BiomeLibrary.new(
		PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY, create_temp_dir("biomes")])
	)


func after_test() -> void:
	clean_temp_dir()


func test_a_picture_has_the_id_of_its_level_and_a_fingerprint() -> void:
	var shape: RegEx = RegEx.create_from_string("^mine_[0-9a-f]{6}$")

	assert_object(shape.search(_library.id_of(_level()))).is_not_null()


func test_a_level_that_looks_the_same_keeps_the_id_of_its_picture() -> void:
	var renamed: Level = _level()
	renamed.name = "Another name"
	renamed.difficulty = 4

	assert_str(_library.id_of(renamed)).is_equal(_library.id_of(_level()))


func test_another_biome_gives_another_id() -> void:
	var moved: Level = _level()
	moved.biome = &"coral_cliff"

	assert_str(_library.id_of(moved)).is_not_equal(_library.id_of(_level()))


func test_another_sun_gives_another_id() -> void:
	var sunny: Level = _level()
	sunny.environment = LevelEnvironmentConfig.new()
	sunny.environment.sun = SunConfig.new()

	assert_str(_library.id_of(sunny)).is_not_equal(_library.id_of(_level()))


func test_a_changed_hole_gives_another_id() -> void:
	_library.holes = HoleLibrary.new(PackedStringArray([create_temp_dir("holes")]))
	var hole: HoleData = HoleData.store.load_from(HOLE_FILE).value
	_library.holes.save(HOLE, hole)
	var before: StringName = _library.id_of(_level())

	hole.ground_depth -= 1
	_library.holes.save(HOLE, hole)

	assert_str(_library.id_of(_level())).is_not_equal(before)


func test_a_changed_biome_gives_another_id() -> void:
	_save_a_biome_of_their_own(&"moon_harbour")
	var level: Level = _level()
	level.biome = &"own"
	var before: StringName = _library.id_of(level)

	_save_a_biome_of_their_own(&"coral_cliff")

	assert_str(_library.id_of(level)).is_not_equal(before)


func test_a_level_with_no_biome_is_in_that_of_its_hole() -> void:
	var hole: HoleData = HoleData.store.load_from(HOLE_FILE).value
	var level: Level = _level()
	level.biome = &""

	assert_str(_library.biome_of(level)).is_equal(hole.biome)


func test_a_level_whose_hole_is_not_there_has_no_picture() -> void:
	var lost: Level = _level()
	lost.hole = &"not_there"

	assert_str(_library.id_of(lost)).is_empty()
	assert_object(_library.picture_of(lost)).is_null()
	assert_object(_library.take_missing()).is_null()


func test_a_level_with_the_longest_id_has_a_picture_too() -> void:
	var level: Level = _level()
	level.id = StringName("a".repeat(StorageId.MAX_LENGTH))

	_save(level)

	assert_int(_library.picture_of(level).get_width()).is_equal(4)


func test_two_levels_with_long_ids_that_start_the_same_keep_a_picture_each() -> void:
	var first: Level = _level()
	first.id = StringName("a".repeat(StorageId.MAX_LENGTH - 2) + "_1")
	var second: Level = _level()
	second.id = StringName("a".repeat(StorageId.MAX_LENGTH - 2) + "_2")
	second.biome = &"coral_cliff"

	_save(first)
	_save(second)

	assert_int(_library.picture_of(first).get_width()).is_equal(4)
	assert_int(_library.picture_of(second).get_width()).is_equal(4)


func test_the_picture_that_ships_comes_before_one_of_the_device() -> void:
	_library.is_in_project = false
	var id: StringName = _save(_level())
	var image: Image = Image.create_empty(6, 8, false, Image.FORMAT_RGBA8)
	image.save_png(_shipped.path_join("%s.png" % id))

	assert_int(_library.picture_of(_level()).get_width()).is_equal(6)


func test_a_missing_picture_is_there_empty_and_waits_to_be_drawn() -> void:
	var picture: Texture2D = _library.picture_of(_level())

	assert_int(picture.get_width()).is_equal(0)
	assert_object(_library.take_missing().picture).is_same(picture)
	assert_object(_library.take_missing()).is_null()


func test_the_missing_one_asked_for_last_comes_first() -> void:
	var other: Level = _level()
	other.id = &"other"
	_library.picture_of(_level())
	_library.picture_of(other)
	_library.picture_of(_level())

	assert_str(_library.take_missing().level.id).is_equal("mine")
	assert_str(_library.take_missing().level.id).is_equal("other")
	assert_object(_library.take_missing()).is_null()


func test_in_the_project_a_picture_is_saved_in_it_with_how_to_import_it() -> void:
	var id: StringName = _save(_level())

	assert_int(_library.picture_of(_level()).get_width()).is_equal(4)
	assert_array(_files_in(_shipped)).contains_exactly_in_any_order(_with_import(id))
	assert_array(_files_in(_saved)).is_empty()
	var settings := ConfigFile.new()
	settings.load(_shipped.path_join("%s.png.import" % id))
	assert_bool(settings.get_value("params", "compress/high_quality")).is_true()


func test_an_exported_game_saves_it_on_the_device() -> void:
	_library.is_in_project = false

	var id: StringName = _save(_level())

	assert_int(_library.picture_of(_level()).get_width()).is_equal(4)
	assert_array(_files_in(_saved)).contains_exactly(["%s.png" % id])
	assert_array(_files_in(_shipped)).is_empty()


func test_one_under_a_biome_of_their_own_never_gets_into_the_project() -> void:
	_save_a_biome_of_their_own(&"moon_harbour")
	var level: Level = _level()
	level.biome = &"own"

	_save(level)

	assert_array(_files_in(_shipped)).is_empty()
	assert_array(_files_in(_saved)).has_size(1)


func test_a_new_picture_takes_the_place_of_the_outdated_one_of_its_level_alone() -> void:
	var other: Level = _level()
	other.id = &"mine_too"
	var kept: StringName = _save(other)
	_save(_level())
	var changed: Level = _level()
	changed.biome = &"coral_cliff"

	var id: StringName = _save(changed)

	assert_array(_files_in(_shipped)).contains_exactly_in_any_order(
		_with_import(kept) + _with_import(id)
	)


func test_a_file_that_is_no_picture_counts_as_missing() -> void:
	var id: StringName = _save(_level())
	var file := FileAccess.open(_shipped.path_join("%s.png" % id), FileAccess.WRITE)
	file.store_string("no picture")
	file.close()

	assert_int(_library.picture_of(_level()).get_width()).is_equal(0)
	assert_object(_library.take_missing()).is_not_null()


func _level() -> Level:
	var level := Level.new()
	level.id = &"mine"
	level.hole = HOLE
	level.biome = &"moon_harbour"
	return level


## Returns the id of the picture.
func _save(level: Level) -> StringName:
	var image: Image = Image.create_empty(4, 8, false, Image.FORMAT_RGBA8)
	assert_int(_library.add_picture(level, image)).is_equal(OK)
	return _library.id_of(level)


## The files of a picture that ships.
func _with_import(id: StringName) -> Array:
	return ["%s.png" % id, "%s.png.import" % id]


func _save_a_biome_of_their_own(like: StringName) -> void:
	_library.biomes.save(&"own", BiomeLibrary.new().read(like).value)


func _files_in(directory: String) -> Array:
	return Array(DirAccess.get_files_at(directory))
