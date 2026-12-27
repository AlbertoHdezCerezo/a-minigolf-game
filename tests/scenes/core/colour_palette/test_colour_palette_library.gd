extends GdUnitTestSuite
## ColourPaletteLibrary: it lists the saved palettes and the colours of the game's biomes
## by id, saves and deletes the saved ones only, and makes an id no palette has. EDIT-13.

const BIOMES: String = "user://test_colour_palette_library/biomes"
const SAVED: String = "user://test_colour_palette_library/saved"

var _library: ColourPaletteLibrary


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(BIOMES)
	var biomes := BiomeLibrary.new(PackedStringArray([BIOMES]))
	var moon := BiomeConfig.new()
	moon.resource_name = "Moon"
	moon.palette = PaletteConfig.new()
	moon.palette.flag_color = Color("#102030")
	biomes.save(&"moon", moon)
	_library = ColourPaletteLibrary.new(SAVED, biomes)


func after_test() -> void:
	for folder: String in [BIOMES, SAVED]:
		if DirAccess.dir_exists_absolute(folder):
			for file: String in DirAccess.get_files_at(folder):
				DirAccess.remove_absolute(folder.path_join(file))
			DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(BIOMES.get_base_dir())


func _palette(name: String) -> ColourPalette:
	var palette := ColourPalette.new()
	palette.resource_name = name
	palette.colours = {&"sky/top_color": Color("#010203")}
	return palette


func test_the_game_has_the_colours_of_each_of_its_biomes() -> void:
	var library := ColourPaletteLibrary.new(SAVED)

	assert_array(library.ids()).contains([BiomeLibrary.DEFAULT])
	var palette: ColourPalette = library.read(BiomeLibrary.DEFAULT).value
	assert_array(palette.colours.keys()).is_equal(ColourPalette.keys())


func test_palettes_are_listed_by_id_in_alphabetical_order() -> void:
	_library.save(&"zest", _palette("Zest"))
	_library.save(&"dusk", _palette("Dusk"))

	assert_array(_library.ids()).is_equal([&"dusk", &"moon", &"zest"])


func test_the_colours_of_a_biome_are_read_as_a_palette_with_its_name() -> void:
	var palette: ColourPalette = _library.read(&"moon").value

	assert_str(palette.resource_name).is_equal("Moon")
	assert_that(palette.colours[&"palette/flag_color"]).is_equal(Color("#102030"))
	assert_bool(_library.is_saved(&"moon")).is_false()


func test_a_saved_palette_is_read_back() -> void:
	assert_int(_library.save(&"dusk", _palette("Dusk"))).is_equal(OK)

	var palette: ColourPalette = _library.read(&"dusk").value
	assert_str(palette.resource_name).is_equal("Dusk")
	assert_that(palette.colours[&"sky/top_color"]).is_equal(Color("#010203"))
	assert_bool(_library.is_saved(&"dusk")).is_true()


func test_a_saved_palette_takes_the_place_of_one_of_the_game() -> void:
	_library.save(&"moon", _palette("My moon"))

	var palette: ColourPalette = _library.read(&"moon").value
	assert_array(_library.ids()).is_equal([&"moon"])
	assert_str(palette.resource_name).is_equal("My moon")


func test_a_palette_that_is_not_there_is_refused() -> void:
	assert_that(_library.read(&"nowhere").value).is_null()


func test_a_palette_is_not_saved_under_what_is_not_an_id() -> void:
	assert_int(_library.save(&"../dusk", _palette("Dusk"))).is_equal(ERR_INVALID_PARAMETER)


func test_a_saved_palette_is_deleted() -> void:
	_library.save(&"dusk", _palette("Dusk"))

	assert_int(_library.delete(&"dusk")).is_equal(OK)

	assert_array(_library.ids()).is_equal([&"moon"])


func test_a_palette_of_the_game_is_not_deleted() -> void:
	assert_int(_library.delete(&"moon")).is_equal(ERR_DOES_NOT_EXIST)

	assert_array(_library.ids()).is_equal([&"moon"])


func test_a_free_id_is_made_from_a_name() -> void:
	assert_str(_library.free_id("Dusk & Dawn!")).is_equal("dusk___dawn")
	assert_str(_library.free_id("¡!")).is_equal("palette")


func test_a_free_id_is_not_one_a_palette_has_nor_one_that_is_taken() -> void:
	assert_str(_library.free_id("Moon")).is_equal("moon_2")
	assert_str(_library.free_id("Moon", [&"moon_2"])).is_equal("moon_3")


func test_a_free_id_is_never_longer_than_an_id_can_be() -> void:
	var id: StringName = _library.free_id("a".repeat(200), [StringName("a".repeat(64))])

	assert_bool(StorageId.is_valid(id)).is_true()
	assert_str(id).ends_with("_2")
