extends GdUnitTestSuite
## LevelEditorLevelBrowserItem: a level as the window of the levels lists it, called by its
## name and noted by when it was last saved, or that it comes with the game. EDIT-18, ARC-21.


func test_it_is_called_by_its_id_and_the_name_of_its_level() -> void:
	var item := LevelEditorLevelBrowserItem.new(&"moon_pond")

	item.show_level(_level("Moon Pond"), 0, false, false)

	assert_str(item.id).is_equal("moon_pond")
	assert_str(item.title).is_equal("Moon Pond")


func test_a_level_with_no_name_is_called_so() -> void:
	var item := LevelEditorLevelBrowserItem.new(&"untitled")

	item.show_level(_level(""), 0, false, false)

	assert_str(item.title).is_equal("Untitled level")


func test_one_of_the_game_says_so_and_whether_it_is_open() -> void:
	var item := LevelEditorLevelBrowserItem.new(&"tower_stair")

	item.show_level(_level("Tower Stair"), 0, false, false)
	assert_str(item.note).is_equal("Comes with the game")

	item.show_level(_level("Tower Stair"), 0, true, false)
	assert_str(item.note).is_equal("Open now · comes with the game")


func test_a_saved_one_says_when_by_the_clock_of_the_device() -> void:
	var item := LevelEditorLevelBrowserItem.new(&"moon_pond")
	var this_year: int = Time.get_date_dict_from_system().year
	var saved_at: int = _third_of_december(this_year)

	item.show_level(_level("Moon Pond"), saved_at, false, false)
	assert_str(item.note).is_equal("Last saved: 3 Dec, 14:02")

	item.show_level(_level("Moon Pond"), saved_at, true, false)
	assert_str(item.note).is_equal("Open now · last saved: 3 Dec, 14:02")


func test_one_saved_in_another_year_says_which() -> void:
	var item := LevelEditorLevelBrowserItem.new(&"moon_pond")

	item.show_level(_level("Moon Pond"), _third_of_december(2020), false, false)

	assert_str(item.note).is_equal("Last saved: 3 Dec 2020, 14:02")


func test_every_level_can_be_copied_and_only_a_saved_one_deleted() -> void:
	var item := LevelEditorLevelBrowserItem.new(&"tower_stair")

	item.show_level(_level("Tower Stair"), 0, false, false)
	assert_bool(item.can_be_copied).is_true()
	assert_bool(item.can_be_deleted).is_false()

	item.show_level(_level("Tower Stair"), 100, false, false)
	assert_bool(item.can_be_copied).is_true()
	assert_bool(item.can_be_deleted).is_true()


func test_it_is_marked_while_it_has_changes_not_saved() -> void:
	var item := LevelEditorLevelBrowserItem.new(&"moon_pond")

	item.show_level(_level("Moon Pond"), 0, true, true)
	assert_bool(item.is_changed).is_true()

	item.show_level(_level("Moon Pond"), 0, true, false)
	assert_bool(item.is_changed).is_false()


func test_a_picture_changes_in_place_and_none_leaves_the_one_it_has() -> void:
	var item := LevelEditorLevelBrowserItem.new(&"moon_pond")
	var picture: Texture2D = item.picture

	item.show_picture(_image(), _biome(Color.RED))
	item.show_picture(null, _biome(Color.RED))

	assert_object(item.picture).is_same(picture)
	assert_that(picture.get_size()).is_equal(Vector2(8.0, 4.0))


func test_it_needs_a_picture_again_once_it_is_saved_or_its_biome_changes() -> void:
	var item := LevelEditorLevelBrowserItem.new(&"moon_pond")
	item.show_level(_level("Moon Pond"), 100, false, false)
	assert_bool(item.needs_picture(_biome(Color.RED))).is_true()

	item.show_picture(_image(), _biome(Color.RED))
	assert_bool(item.needs_picture(_biome(Color.RED))).is_false()
	assert_bool(item.needs_picture(_biome(Color.BLUE))).is_true()

	item.show_level(_level("Moon Pond"), 200, false, false)
	assert_bool(item.needs_picture(_biome(Color.RED))).is_true()


## Returns the third of December of [param year] at 14:02 by the clock of this device, in
## seconds since 1970.
func _third_of_december(year: int) -> int:
	var ahead: int = Time.get_time_zone_from_system().bias
	return Time.get_unix_time_from_datetime_string("%d-12-03T14:02:00" % year) - ahead * 60


func _image() -> Image:
	return Image.create_empty(8, 4, false, Image.FORMAT_RGBA8)


func _biome(sky_top: Color) -> BiomeConfig:
	var biome := BiomeConfig.new()
	for section: StringName in BiomeFormat.SECTIONS:
		biome.set(section, BiomeFormat.new_part(section))
	biome.sky.top_color = sky_top
	return biome


func _level(name: String) -> HoleData:
	var level := HoleData.new()
	level.name = name
	return level
