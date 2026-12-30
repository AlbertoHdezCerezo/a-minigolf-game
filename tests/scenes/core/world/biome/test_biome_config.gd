extends GdUnitTestSuite
## BiomeConfig: a copy shares nothing with it, and it says the settings another biome has
## another value for, and its sky as a gradient. ARC-04.


func test_a_copy_has_its_name_its_soundscape_and_its_settings_and_shares_no_part() -> void:
	var biome := BiomeConfig.new()
	biome.resource_name = "Dusk"
	biome.soundscape = &"garden"
	biome.fog = FogConfig.new()
	biome.fog.strength = 0.25

	var copy: BiomeConfig = biome.copy()

	assert_str(copy.resource_name).is_equal("Dusk")
	assert_str(copy.soundscape).is_equal("garden")
	assert_float(copy.fog.strength).is_equal(0.25)
	assert_object(copy.fog).is_not_same(biome.fog)


func test_a_copy_has_every_part_also_the_ones_left_empty() -> void:
	var copy: BiomeConfig = BiomeConfig.new().copy()

	for section: StringName in BiomeFormat.SECTIONS:
		assert_object(copy.get(section)).is_not_null()


func test_a_biome_differs_nowhere_from_its_copy() -> void:
	var biome: BiomeConfig = BiomeConfig.new().copy()

	assert_array(biome.differs_at(biome.copy())).is_empty()


func test_it_says_each_setting_that_differs_by_its_part() -> void:
	var biome: BiomeConfig = BiomeConfig.new().copy()
	var other: BiomeConfig = biome.copy()
	other.fog.strength = 0.25
	other.sky.top_color = Color("#102030")

	assert_array(biome.differs_at(other)).contains_exactly_in_any_order(
		[&"fog/strength", &"sky/top_color"]
	)


func test_another_kind_of_sky_differs_at_its_kind_and_at_what_only_one_has() -> void:
	var biome: BiomeConfig = BiomeConfig.new().copy()
	var other: BiomeConfig = biome.copy()
	other.sky_shape = SkyShapeFactory.as_kind(other.sky_shape, SkyShapeConfig.Kind.ARCS)

	assert_array(biome.differs_at(other)).contains_exactly_in_any_order(
		[&"sky_shape/kind", &"sky_shape/curve"]
	)


func test_its_sky_as_a_gradient_goes_from_the_top_colour_down_through_the_centre() -> void:
	var biome: BiomeConfig = BiomeConfig.new().copy()
	biome.sky.top_color = Color("#102030")
	biome.sky.center_color = Color("#405060")
	biome.sky.bottom_color = Color("#708090")
	biome.sky_shape.center_height = 0.25

	var gradient: Gradient = biome.sky_gradient()

	assert_that(gradient.sample(0.0)).is_equal(Color("#102030"))
	assert_that(gradient.sample(0.75)).is_equal(Color("#405060"))
	assert_that(gradient.sample(1.0)).is_equal(Color("#708090"))


func test_a_biome_without_a_sky_has_no_gradient() -> void:
	assert_object(BiomeConfig.new().sky_gradient()).is_null()


func test_it_says_the_colour_of_its_sky_at_a_height_of_the_screen() -> void:
	var biome: BiomeConfig = BiomeConfig.new().copy()
	biome.sky.top_color = Color.BLACK
	biome.sky.center_color = Color.WHITE
	biome.sky.bottom_color = Color.RED
	biome.sky_shape.center_height = 0.6

	assert_object(biome.sky_color_at(1.0)).is_equal(Color.BLACK)
	assert_object(biome.sky_color_at(0.6)).is_equal(Color.WHITE)
	assert_object(biome.sky_color_at(0.0)).is_equal(Color.RED)


func test_a_short_reach_keeps_the_colours_of_its_sky_close_to_the_centre() -> void:
	var biome: BiomeConfig = BiomeConfig.new().copy()
	biome.sky.top_color = Color.BLACK
	biome.sky.center_color = Color.WHITE
	biome.sky.bottom_color = Color.RED
	biome.sky_shape.center_height = 0.6
	biome.sky_shape.top_reach = 0.3
	biome.sky_shape.bottom_reach = 0.0

	assert_object(biome.sky_color_at(0.75)).is_equal(Color.BLACK)
	assert_object(biome.sky_color_at(0.6)).is_equal(Color.WHITE)
	assert_object(biome.sky_color_at(0.55)).is_equal(Color.RED)


func test_without_a_shape_its_sky_is_read_as_its_top_colour() -> void:
	var biome := BiomeConfig.new()
	biome.sky = SkyConfig.new()
	biome.sky.top_color = Color.RED

	assert_object(biome.sky_color_at(0.2)).is_equal(Color.RED)
