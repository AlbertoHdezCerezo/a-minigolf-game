extends GdUnitTestSuite
## BiomeFile: a biome is read from and written to a JSON file a person can write by hand, a
## setting left out keeps its default, and a file that is not a biome is refused with a
## reason.

const FOLDER: String = "user://test_biome_file"


func after() -> void:
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	DirAccess.remove_absolute(FOLDER)


func test_a_biome_reads_back_as_it_was_written() -> void:
	var biome: BiomeConfig = _biome()
	biome.resource_name = "Mine"
	biome.palette.ground_lit_color = Color("#102030")
	biome.depth.strength = 0.25
	biome.fog.bottom = -3.5

	var read: BiomeFile = BiomeFile.parse(BiomeFile.to_text(biome))

	assert_str(read.error).is_empty()
	assert_str(read.biome.resource_name).is_equal("Mine")
	assert_that(read.biome.palette.ground_lit_color).is_equal(Color("#102030"))
	assert_float(read.biome.depth.strength).is_equal_approx(0.25, 0.0001)
	assert_float(read.biome.fog.bottom).is_equal_approx(-3.5, 0.0001)


func test_the_text_holds_every_setting_of_every_part() -> void:
	var data: Dictionary = JSON.parse_string(BiomeFile.to_text(_biome()))

	for section: StringName in BiomeFile.SECTIONS:
		var part: EditableConfig = _biome().get(section)
		var values: Dictionary = data[String(section)]
		for property: Dictionary in part.get_editable_properties():
			var usage: int = property["usage"]
			if usage & PROPERTY_USAGE_GROUP == 0:
				assert_bool(values.has(property["name"])).is_true()


func test_a_colour_is_written_as_a_hex_text() -> void:
	var biome: BiomeConfig = _biome()
	biome.palette.flag_color = Color("#FFC93D")

	var data: Dictionary = JSON.parse_string(BiomeFile.to_text(biome))

	var palette: Dictionary = data["palette"]
	assert_str(palette["flag_color"]).is_equal("#FFC93D")


func test_a_setting_left_out_keeps_its_default() -> void:
	var read: BiomeFile = BiomeFile.parse('{"version": 1, "palette": {"cup_color": "#000000"}}')

	assert_str(read.error).is_empty()
	assert_that(read.biome.palette.cup_color).is_equal(Color.BLACK)
	assert_that(read.biome.palette.flag_color).is_equal(PaletteConfig.new().flag_color)
	assert_object(read.biome.sky).is_not_null()
	assert_object(read.biome.fog).is_not_null()


func test_a_biome_is_saved_to_a_file_and_read_from_it() -> void:
	var path: String = FOLDER.path_join("saved.json")
	var biome: BiomeConfig = _biome()
	biome.sky.center_color = Color("#123456")

	assert_int(BiomeFile.write(biome, path)).is_equal(OK)

	assert_that(BiomeFile.read(path).biome.sky.center_color).is_equal(Color("#123456"))
	assert_bool(FileAccess.file_exists(path + ".tmp")).is_false()


func test_a_file_that_is_not_there_is_refused() -> void:
	var read: BiomeFile = BiomeFile.read(FOLDER.path_join("nothing.json"))

	assert_object(read.biome).is_null()
	assert_str(read.error).contains("no biome file")


@warning_ignore("unused_parameter")
func test_a_file_that_is_not_a_biome_is_refused(
	text: String,
	reason: String,
	_test_parameters := [
		["{", "Line"],
		["[]", "one JSON object"],
		["{}", "version"],
		['{"version": 2}', "version"],
		['{"version": 1, "name": 3}', "name"],
		['{"version": 1, "colours": {}}', 'no "colours"'],
		['{"version": 1, "palette": []}', "palette is an object"],
		['{"version": 1, "palette": {"floor_color": "#FFFFFF"}}', 'no setting "floor_color"'],
		['{"version": 1, "palette": {"floor_top_color": "#FFFFFF\\n"}}', "is a colour"],
		['{"version": 1, "palette": {"cup_color": "red"}}', "cup_color is a colour"],
		['{"version": 1, "palette": {"cup_color": "#12345"}}', "cup_color is a colour"],
		['{"version": 1, "palette": {"cup_color": 3}}', "cup_color is a colour"],
		['{"version": 1, "depth": {"strength": "a lot"}}', "strength is a number"],
		['{"version": 1, "depth": {"strength": 2}}', "strength is between"],
		['{"version": 1, "sun": {"elevation_degrees": 1e300}}', "elevation_degrees is between"],
	]
) -> void:
	var read: BiomeFile = BiomeFile.parse(text)

	assert_object(read.biome).is_null()
	assert_str(read.error).contains(reason)


func _biome() -> BiomeConfig:
	return BiomeFile.parse('{"version": 1}').biome
