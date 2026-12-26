extends GdUnitTestSuite
## BiomeFormat: a biome is written as a JSON text a person can write by hand and read back
## the same, a setting left out keeps its default, and a text that is not a biome is refused
## with a reason.

var _format := BiomeFormat.new()


func test_a_biome_reads_back_as_it_was_written() -> void:
	var biome: BiomeConfig = _biome()
	biome.resource_name = "Mine"
	biome.palette.ground_lit_color = Color("#102030")
	biome.depth.strength = 0.25
	biome.fog.bottom = -3.5

	var parsed: Parsed = _format.parse(_format.to_text(biome))

	assert_str(parsed.error).is_empty()
	var read: BiomeConfig = parsed.value
	assert_str(read.resource_name).is_equal("Mine")
	assert_that(read.palette.ground_lit_color).is_equal(Color("#102030"))
	assert_float(read.depth.strength).is_equal_approx(0.25, 0.0001)
	assert_float(read.fog.bottom).is_equal_approx(-3.5, 0.0001)


func test_the_text_holds_every_setting_of_every_part() -> void:
	var data: Dictionary = JSON.parse_string(_format.to_text(_biome()))

	for section: StringName in BiomeFormat.SECTIONS:
		var part: EditableConfig = _biome().get(section)
		var values: Dictionary = data[String(section)]
		for property: Dictionary in part.get_editable_properties():
			var usage: int = property["usage"]
			if usage & PROPERTY_USAGE_GROUP == 0:
				assert_bool(values.has(property["name"])).is_true()


func test_a_colour_is_written_as_a_hex_text() -> void:
	var biome: BiomeConfig = _biome()
	biome.palette.flag_color = Color("#FFC93D")

	var data: Dictionary = JSON.parse_string(_format.to_text(biome))

	var palette: Dictionary = data["palette"]
	assert_str(palette["flag_color"]).is_equal("#FFC93D")


func test_a_setting_left_out_keeps_its_default() -> void:
	var parsed: Parsed = _format.parse('{"version": 1, "palette": {"cup_color": "#000000"}}')

	assert_str(parsed.error).is_empty()
	var read: BiomeConfig = parsed.value
	assert_that(read.palette.cup_color).is_equal(Color.BLACK)
	assert_that(read.palette.flag_color).is_equal(PaletteConfig.new().flag_color)
	assert_object(read.sky).is_not_null()
	assert_object(read.fog).is_not_null()


@warning_ignore("unused_parameter")
func test_a_file_that_is_not_a_biome_is_refused(
	text: String,
	reason: String,
	_test_parameters := [
		["{", "Not JSON"],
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
		['{"version": 1, "fog": {"strength": 1e300}}', "strength is between"],
	]
) -> void:
	var parsed: Parsed = _format.parse(text)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains(reason)


func _biome() -> BiomeConfig:
	return _format.parse('{"version": 1}').value
