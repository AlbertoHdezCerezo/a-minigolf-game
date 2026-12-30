extends GdUnitTestSuite
## LevelEnvironmentConfig: its list of parts names every setting it has, with the config each
## one takes, and an environment is completed with the usual one where it leaves a part out.
## LVL-08, SCN-05.


func test_every_setting_is_in_the_list_of_parts_with_its_config() -> void:
	var listed: Dictionary[String, String] = {}
	for part: StringName in LevelEnvironmentConfig.PARTS:
		listed[String(part)] = LevelEnvironmentConfig.PARTS[part].get_global_name()
	var settings: Dictionary[String, String] = {}
	for setting: Dictionary in LevelEnvironmentConfig.new().get_editable_properties():
		settings[setting["name"]] = setting["class_name"]

	assert_dict(listed).is_equal(settings)


func test_a_part_left_out_is_the_usual_one() -> void:
	var usual := LevelEnvironmentConfig.new()
	usual.sun = SunConfig.new()
	usual.wind = WindConfig.new()
	var own := LevelEnvironmentConfig.new()
	own.wind = WindConfig.new()

	var whole: LevelEnvironmentConfig = own.completed_with(usual)

	assert_object(whole.wind).is_same(own.wind)
	assert_object(whole.sun).is_same(usual.sun)
	assert_object(own.sun).is_null()
