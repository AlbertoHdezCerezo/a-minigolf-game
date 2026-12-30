extends GdUnitTestSuite
## ColourPalette: it takes every colour of a biome and none of its numbers, copies the
## colours it holds into a biome and leaves the rest, and says where it differs from
## another. EDIT-13, ART-01.


func _biome() -> BiomeConfig:
	var biome := BiomeConfig.new()
	for section: StringName in BiomeFormat.SECTIONS:
		biome.set(section, BiomeFormat.new_part(section))
	return biome


func test_a_biome_has_the_colours_of_its_palette_its_sky_its_ambient_and_its_depth() -> void:
	var keys: Array[StringName] = ColourPalette.keys()

	assert_int(keys.size()).is_equal(23)
	assert_array(keys).contains(
		[&"palette/flag_color", &"sky/disc_color", &"ambient/shadow_tint", &"depth/color"]
	)
	assert_array(keys).not_contains([&"depth/strength", &"fog/top"])


func test_it_takes_every_colour_of_a_biome_and_its_name() -> void:
	var biome: BiomeConfig = _biome()
	biome.resource_name = "Dusk"
	biome.palette.flag_color = Color("#102030")
	biome.depth.color = Color("#405060")

	var palette: ColourPalette = ColourPalette.of(biome)

	assert_str(palette.resource_name).is_equal("Dusk")
	assert_array(palette.colours.keys()).is_equal(ColourPalette.keys())
	assert_that(palette.colours[&"palette/flag_color"]).is_equal(Color("#102030"))
	assert_that(palette.colours[&"depth/color"]).is_equal(Color("#405060"))


func test_it_takes_no_colour_of_a_part_the_biome_leaves_empty() -> void:
	var biome: BiomeConfig = _biome()
	biome.sky = null

	var palette: ColourPalette = ColourPalette.of(biome)

	assert_bool(palette.colours.has(&"sky/top_color")).is_false()
	assert_bool(palette.colours.has(&"palette/cup_color")).is_true()


func test_applied_it_copies_its_colours_into_the_biome() -> void:
	var palette := ColourPalette.new()
	palette.colours = {&"palette/cup_color": Color("#010203"), &"sky/top_color": Color("#040506")}
	var biome: BiomeConfig = _biome()

	palette.apply_to(biome)

	assert_that(biome.palette.cup_color).is_equal(Color("#010203"))
	assert_that(biome.sky.top_color).is_equal(Color("#040506"))


func test_applied_it_leaves_the_numbers_and_the_colours_it_does_not_hold() -> void:
	var palette := ColourPalette.new()
	palette.colours = {&"depth/color": Color("#010203")}
	var biome: BiomeConfig = _biome()
	biome.depth.strength = 0.5
	biome.palette.flag_color = Color("#AABBCC")

	palette.apply_to(biome)

	assert_float(biome.depth.strength).is_equal_approx(0.5, 0.0001)
	assert_that(biome.palette.flag_color).is_equal(Color("#AABBCC"))


func test_applied_it_announces_the_change_of_each_part_it_colours() -> void:
	var palette := ColourPalette.new()
	palette.colours = {&"depth/color": Color("#010203")}
	var biome: BiomeConfig = _biome()
	var changes: Array[bool] = []
	biome.depth.changed.connect(func() -> void: changes.append(true))

	palette.apply_to(biome)

	assert_int(changes.size()).is_equal(1)


func test_applied_it_leaves_a_part_the_biome_leaves_empty() -> void:
	var palette: ColourPalette = ColourPalette.of(_biome())
	var biome: BiomeConfig = _biome()
	biome.sky = null

	palette.apply_to(biome)

	assert_object(biome.sky).is_null()


func test_no_link_is_kept_with_the_biome_it_was_taken_from() -> void:
	var biome: BiomeConfig = _biome()
	var palette: ColourPalette = ColourPalette.of(biome)
	var before: Color = palette.colours[&"palette/flag_color"]

	biome.palette.flag_color = before.inverted()

	assert_that(palette.colours[&"palette/flag_color"]).is_equal(before)


func test_it_matches_the_biome_that_has_its_colours() -> void:
	var biome: BiomeConfig = _biome()
	var palette: ColourPalette = ColourPalette.of(biome)

	assert_bool(palette.matches(biome)).is_true()

	biome.palette.flag_color = biome.palette.flag_color.inverted()

	assert_bool(palette.matches(biome)).is_false()


func test_one_that_holds_no_colour_matches_no_biome() -> void:
	assert_bool(ColourPalette.new().matches(_biome())).is_false()


func test_it_says_which_of_its_colours_another_does_not_hold_the_same() -> void:
	var palette: ColourPalette = ColourPalette.of(_biome())
	var other: ColourPalette = palette.copy()
	other.colours[&"sky/top_color"] = Color("#010203")
	other.colours.erase(&"depth/color")

	assert_array(palette.differs_at(other)).is_equal([&"sky/top_color", &"depth/color"])
	assert_array(palette.differs_at(palette.copy())).is_empty()


func test_a_copy_is_changed_apart_from_it() -> void:
	var palette: ColourPalette = ColourPalette.of(_biome())
	palette.resource_name = "Dusk"
	var copy: ColourPalette = palette.copy()

	copy.colours[&"sky/top_color"] = Color("#010203")
	copy.resource_name = "Dawn"

	assert_str(palette.resource_name).is_equal("Dusk")
	assert_that(palette.colours[&"sky/top_color"]).is_equal(SkyConfig.new().top_color)
