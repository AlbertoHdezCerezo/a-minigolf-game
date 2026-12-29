extends GdUnitTestSuite
## LevelLibrary: the levels that ship with the game are found by the name of their file, which
## the level read then knows as its id. What any library does with its files is tested with
## FileLibrary. LVL-07, ARC-27.


func test_a_level_of_the_game_is_read_and_knows_its_id() -> void:
	var parsed: Parsed = LevelLibrary.new().read(&"stair_at_dusk")

	assert_str(parsed.error).is_empty()
	var level: Level = parsed.value
	assert_str(level.id).is_equal("stair_at_dusk")
	assert_str(level.name).is_equal("Stair at dusk")


func test_a_level_that_is_not_there_is_refused() -> void:
	var parsed: Parsed = LevelLibrary.new().read(&"nowhere")

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).is_not_empty()
