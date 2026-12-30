extends GdUnitTestSuite
## ColourPaletteFormat: a palette is written as a JSON text a person can write by hand and
## read back the same, with only the colours it holds, and a text that is not a palette is
## refused with a reason. EDIT-13.

var _format := ColourPaletteFormat.new()


func test_a_palette_reads_back_as_it_was_written() -> void:
	var palette := ColourPalette.new()
	palette.resource_name = "Dusk"
	palette.colours = {&"palette/flag_color": Color("#FFC93D"), &"sky/top_color": Color("#3A3647")}

	var parsed: Parsed = _format.parse(_format.to_text(palette))

	assert_str(parsed.error).is_empty()
	var read: ColourPalette = parsed.value
	assert_str(read.resource_name).is_equal("Dusk")
	assert_dict(read.colours).is_equal(palette.colours)


func test_the_text_holds_the_colours_under_the_names_a_biome_file_has() -> void:
	var palette := ColourPalette.new()
	palette.colours = {&"palette/flag_color": Color("#FFC93D")}

	var data: Dictionary = JSON.parse_string(_format.to_text(palette))

	assert_dict(data).is_equal({"version": 1.0, "name": "", "palette": {"flag_color": "#FFC93D"}})


func test_a_colour_left_out_is_not_held() -> void:
	var parsed: Parsed = _format.parse('{"version": 1, "sky": {"top_color": "#000000"}}')

	var read: ColourPalette = parsed.value
	assert_array(read.colours.keys()).is_equal([&"sky/top_color"])


@warning_ignore("unused_parameter")
func test_a_text_that_is_not_a_palette_is_refused(
	text: String,
	reason: String,
	_test_parameters := [
		['{"name": "Dusk"}', "version is 1."],
		['{"version": 2}', "version is 1."],
		['{"version": 1, "name": 3}', "name is a text of at most 64 characters."],
		['{"version": 1, "sun": {}}', 'A palette file has no "sun".'],
		['{"version": 1, "sky": "#000000"}', "sky is an object."],
		['{"version": 1, "sky": {"colour": "#000000"}}', 'sky: there is no colour "colour".'],
		[
			'{"version": 1, "depth": {"strength": 0.5}}',
			'depth: there is no colour "strength".',
		],
		['{"version": 1, "fog": {"top": -2}}', 'fog: there is no colour "top".'],
		[
			'{"version": 1, "sky": {"top_color": 3}}',
			'sky: top_color is a colour like "#FBD3C9".',
		],
		[
			'{"version": 1, "sky": {"top_color": "red"}}',
			'sky: top_color is a colour like "#FBD3C9".',
		],
	]
) -> void:
	var parsed: Parsed = _format.parse(text)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).is_equal(reason)


func test_what_is_not_a_palette_has_no_text() -> void:
	assert_str(_format.to_text(BiomeConfig.new())).is_empty()
