extends GdUnitTestSuite
## LevelEditorBiomes: picking the level's biome is an edit that undoes, a new biome is a
## copy saved to its own file, its changes reach the file, and it can be deleted.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const SAVED: String = "user://test_level_editor_biomes"

var _session: LevelEditorSession
var _biomes: LevelEditorBiomes


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_session.level.biome = &"rose_terrace"
	_biomes = LevelEditorBiomes.new(_session)
	_biomes.library = BiomeLibrary.new([BiomeLibrary.SHIPPED_DIRECTORY, SAVED])
	_biomes.refresh()


func after_test() -> void:
	if DirAccess.dir_exists_absolute(SAVED):
		for file: String in DirAccess.get_files_at(SAVED):
			DirAccess.remove_absolute(SAVED.path_join(file))
		DirAccess.remove_absolute(SAVED)


func test_the_biomes_are_listed_by_name_with_the_levels_picked() -> void:
	assert_array(Array(_biomes.get_labels())).is_equal(
		["Coral cliff", "Ember canyon", "Garden at dusk", "Moon harbour", "Rose terrace"]
	)
	assert_int(_biomes.get_picked()).is_equal(4)
	assert_int(_biomes.get_skies().size()).is_equal(5)
	var rose: BiomeConfig = BiomeLibrary.new().read(&"rose_terrace").biome
	assert_bool(_biomes.get_skies()[4][1].is_equal_approx(rose.sky.center_color)).is_true()
	assert_bool(_biomes.can_change()).is_false()
	assert_object(_biomes.start_changing()).is_null()


func test_picking_a_biome_is_one_step_of_undo() -> void:
	_biomes.pick(3)
	_biomes.pick(3)
	_biomes.pick(99)

	assert_str(_session.level.biome).is_equal("moon_harbour")
	assert_str(_session.history.undo_label()).is_equal("Biome")
	_session.undo()
	assert_str(_session.level.biome).is_equal("rose_terrace")
	assert_bool(_session.history.can_undo()).is_false()


func test_a_new_biome_is_a_copy_of_the_levels_in_a_file_of_its_own() -> void:
	var lists: Array[bool] = []
	_biomes.list_changed.connect(func() -> void: lists.append(true))

	var id: StringName = _biomes.make_new()
	var second: StringName = _biomes.make_new()

	assert_str(id).is_equal("custom")
	assert_str(second).is_equal("custom_2")
	assert_str(_session.level.biome).is_equal("custom_2")
	assert_bool(_biomes.can_change()).is_true()
	assert_bool(FileAccess.file_exists(SAVED + "/custom.json")).is_true()
	var copy: BiomeConfig = _biomes.library.read(&"custom").biome
	var source: BiomeConfig = _biomes.library.read(&"rose_terrace").biome
	assert_str(copy.resource_name).is_equal("Custom")
	assert_that(copy.palette.floor_top_color).is_equal(source.palette.floor_top_color)
	assert_array(Array(_biomes.get_labels())).contains(["Custom", "Custom 2"])
	assert_int(lists.size()).is_equal(2)
	_session.undo()
	assert_str(_session.level.biome).is_equal("custom")


func test_the_changes_of_a_biome_reach_its_file() -> void:
	_biomes.make_new()
	var draft: BiomeConfig = _biomes.start_changing()

	draft.palette.set_value(&"wall_top_color", Color.BLUE)
	draft.resource_name = "Blue walls"
	assert_bool(_biomes.is_changing_the_levels()).is_true()
	assert_int(_biomes.save()).is_equal(OK)
	_biomes.stop_changing()

	assert_object(_biomes.draft).is_null()
	assert_int(_biomes.save()).is_equal(ERR_UNCONFIGURED)
	var saved: BiomeConfig = _biomes.library.read(&"custom").biome
	assert_that(saved.palette.wall_top_color).is_equal(Color.BLUE)
	assert_array(Array(_biomes.get_labels())).contains(["Blue walls"])


func test_an_undo_takes_the_level_out_of_the_biome_being_changed() -> void:
	_biomes.make_new()
	_biomes.start_changing()

	_session.undo()

	assert_bool(_biomes.is_changing_the_levels()).is_false()
	_biomes.draft.palette.set_value(&"wall_top_color", Color.BLUE)
	_biomes.stop_changing()
	assert_that(_biomes.library.read(&"custom").biome.palette.wall_top_color).is_equal(Color.BLUE)


func test_a_biome_of_the_persons_own_is_deleted_and_the_level_goes_back() -> void:
	_biomes.make_new()
	_biomes.start_changing()

	_biomes.delete()

	assert_bool(FileAccess.file_exists(SAVED + "/custom.json")).is_false()
	assert_str(_session.level.biome).is_equal("rose_terrace")
	assert_object(_biomes.draft).is_null()
	assert_str(_session.history.undo_label()).is_equal("Delete biome")
	_biomes.delete()
	assert_str(_session.level.biome).is_equal("rose_terrace")
	assert_bool(FileAccess.file_exists("res://resources/core/biomes/rose_terrace.json")).is_true()
