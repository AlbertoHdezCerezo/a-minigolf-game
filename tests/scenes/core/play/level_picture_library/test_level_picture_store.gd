extends GdUnitTestSuite
## LevelPictureStore: a picture is called after its level and what it looks like, so one of a level
## that changed is not found any more; a new one takes the place of the outdated one; and it is
## saved in the project, or on the device once the game is exported. FRONT-07, ARC-35.

const HOLE: StringName = &"tower_stair"
const HOLE_FILE: String = "res://resources/core/holes/tower_stair.json"

var _store: LevelPictureStore
var _shipped: String
var _saved: String


func before_test() -> void:
	_shipped = create_temp_dir("shipped")
	_saved = create_temp_dir("saved")
	_store = LevelPictureStore.new(_shipped, _saved)
	_store.is_in_project = true
	_store.biomes = BiomeLibrary.new(
		PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY, create_temp_dir("biomes")])
	)


func after_test() -> void:
	clean_temp_dir()


func test_a_picture_is_called_after_its_level_and_a_fingerprint() -> void:
	var shape: RegEx = RegEx.create_from_string("^mine\\.[0-9a-f]{6}\\.png$")

	assert_object(shape.search(_store.name_of(_level()))).is_not_null()


func test_a_level_that_looks_the_same_keeps_the_name_of_its_picture() -> void:
	var renamed: Level = _level()
	renamed.name = "Another name"
	renamed.difficulty = 4

	assert_str(_store.name_of(renamed)).is_equal(_store.name_of(_level()))


func test_another_biome_gives_another_name() -> void:
	var moved: Level = _level()
	moved.biome = &"coral_cliff"

	assert_str(_store.name_of(moved)).is_not_equal(_store.name_of(_level()))


func test_another_sun_gives_another_name() -> void:
	var sunny: Level = _level()
	sunny.environment = LevelEnvironmentConfig.new()
	sunny.environment.sun = SunConfig.new()

	assert_str(_store.name_of(sunny)).is_not_equal(_store.name_of(_level()))


func test_a_changed_hole_gives_another_name() -> void:
	_store.holes = HoleLibrary.new(PackedStringArray([create_temp_dir("holes")]))
	var hole: HoleData = HoleData.store.load_from(HOLE_FILE).value
	_store.holes.save(HOLE, hole)
	var before: String = _store.name_of(_level())

	hole.ground_depth -= 1
	_store.holes.save(HOLE, hole)

	assert_str(_store.name_of(_level())).is_not_equal(before)


func test_a_changed_biome_gives_another_name() -> void:
	_save_a_biome_of_their_own(&"moon_harbour")
	var level: Level = _level()
	level.biome = &"own"
	var before: String = _store.name_of(level)

	_save_a_biome_of_their_own(&"coral_cliff")

	assert_str(_store.name_of(level)).is_not_equal(before)


func test_a_level_with_no_biome_is_in_that_of_its_hole() -> void:
	var hole: HoleData = HoleData.store.load_from(HOLE_FILE).value
	var level: Level = _level()
	level.biome = &""

	assert_str(_store.biome_of(level)).is_equal(hole.biome)


func test_a_level_whose_hole_is_not_there_has_no_name() -> void:
	var lost: Level = _level()
	lost.hole = &"not_there"

	assert_str(_store.name_of(lost)).is_empty()


func test_a_missing_picture_is_not_there_to_read() -> void:
	assert_object(_store.read(_store.name_of(_level()))).is_null()


func test_in_the_project_a_picture_is_saved_in_it_with_how_to_import_it() -> void:
	var name: String = _save(_level())

	assert_int(_store.read(name).get_width()).is_equal(4)
	assert_array(_files_in(_shipped)).contains_exactly_in_any_order([name, name + ".import"])
	assert_array(_files_in(_saved)).is_empty()
	var settings := ConfigFile.new()
	settings.load(_shipped.path_join(name + ".import"))
	assert_bool(settings.get_value("params", "compress/high_quality")).is_true()


func test_an_exported_game_saves_it_on_the_device() -> void:
	_store.is_in_project = false

	var name: String = _save(_level())

	assert_int(_store.read(name).get_width()).is_equal(4)
	assert_array(_files_in(_saved)).contains_exactly([name])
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
	var kept: String = _save(other)
	_save(_level())
	var changed: Level = _level()
	changed.biome = &"coral_cliff"

	var name: String = _save(changed)

	assert_array(_files_in(_shipped)).contains_exactly_in_any_order(
		[kept, kept + ".import", name, name + ".import"]
	)


func test_a_picture_in_use_is_read_once() -> void:
	var name: String = _save(_level())
	var first: Texture2D = _store.read(name)

	assert_object(_store.read(name)).is_same(first)


func test_a_file_that_is_no_picture_counts_as_missing() -> void:
	var name: String = _save(_level())
	var file := FileAccess.open(_shipped.path_join(name), FileAccess.WRITE)
	file.store_string("no picture")
	file.close()

	assert_object(_store.read(name)).is_null()


func _level() -> Level:
	var level := Level.new()
	level.id = &"mine"
	level.hole = HOLE
	level.biome = &"moon_harbour"
	return level


## Returns what the picture is called.
func _save(level: Level) -> String:
	var name: String = _store.name_of(level)
	var image: Image = Image.create_empty(4, 8, false, Image.FORMAT_RGBA8)
	assert_int(_store.save(image, level, name)).is_equal(OK)
	return name


func _save_a_biome_of_their_own(like: StringName) -> void:
	_store.biomes.save(&"own", BiomeLibrary.new().read(like).value)


func _files_in(directory: String) -> Array:
	return Array(DirAccess.get_files_at(directory))
