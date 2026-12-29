extends GdUnitTestSuite
## ConfigValues: the settings of a config become the plain values a JSON file holds, and are
## read back with every value checked.


func test_a_colour_becomes_a_hex_text_and_a_number_stays_a_number() -> void:
	var fog := FogConfig.new()
	fog.strength = 0.25
	var sky := SkyConfig.new()
	sky.top_color = Color("#102030")

	assert_float(ConfigValues.of(fog)["strength"]).is_equal(0.25)
	assert_str(ConfigValues.of(sky)["top_color"]).is_equal("#102030")


func test_the_settings_are_listed_without_their_groups() -> void:
	var names: Array[String] = []
	for setting: Dictionary in ConfigValues.settings_of(ArcsSkyShapeConfig.new()):
		names.append(str(setting["name"]))

	assert_array(names).contains(["center_height", "disc_x", "curve"])
	assert_array(names).not_contains(["Disc", "Arcs"])


func test_values_are_read_into_a_config_and_one_left_out_keeps_its_value() -> void:
	var sky := SkyConfig.new()
	var center: Color = sky.center_color

	var reason: String = ConfigValues.read_into(sky, {"top_color": "#102030"})

	assert_str(reason).is_empty()
	assert_that(sky.top_color).is_equal(Color("#102030"))
	assert_that(sky.center_color).is_equal(center)


func test_a_value_that_does_not_fit_its_setting_is_refused_with_a_reason() -> void:
	var sky := SkyConfig.new()
	var fog := FogConfig.new()

	assert_str(ConfigValues.read_into(sky, {"top_color": "red"})).contains("is a colour")
	assert_str(ConfigValues.read_into(sky, {"side_color": "#102030"})).contains("no setting")
	assert_str(ConfigValues.read_into(fog, {"strength": "a lot"})).contains("is a number")
	assert_str(ConfigValues.read_into(fog, {"strength": 2.0})).contains("is between")


func test_a_key_that_is_somebody_elses_to_read_is_skipped() -> void:
	var sky := SkyConfig.new()

	var reason: String = ConfigValues.read_into(sky, {"kind": "rays"}, PackedStringArray(["kind"]))

	assert_str(reason).is_empty()
