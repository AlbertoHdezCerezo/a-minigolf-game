extends GdUnitTestSuite
## LevelLibrary: the levels that ship with the game are read by their id, and a level is
## saved under its name, or as untitled when it has none. What any library does with its
## files is tested with FileLibrary. EDIT-15, ARC-22.


func test_the_levels_of_the_game_are_in_it() -> void:
	var library := LevelLibrary.new(PackedStringArray([LevelLibrary.SHIPPED_DIRECTORY]))

	var parsed: Parsed = library.read(&"tower_stair")

	assert_str(parsed.error).is_empty()
	var level: LevelData = parsed.value
	assert_str(level.name).is_equal("Tower Stair")


func test_a_level_is_known_by_its_name() -> void:
	var library := LevelLibrary.new(PackedStringArray([LevelLibrary.SHIPPED_DIRECTORY]))

	assert_str(library.id_for("Windmill", &"")).is_equal("windmill")
	assert_str(library.id_for("", &"")).is_equal(LevelLibrary.UNTITLED)
	assert_str(library.id_for("Tower Stair", &"")).is_equal("tower_stair_2")
	assert_str(library.id_for("Tower Stair", &"tower_stair")).is_equal("tower_stair")
