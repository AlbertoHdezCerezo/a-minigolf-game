extends GdUnitTestSuite
## The levels that ship with the game: every file reads, and the hole and the biome it names
## are there. LVL-06, LVL-07.


func test_every_level_of_the_game_reads_and_names_what_is_there() -> void:
	var levels := LevelLibrary.new()
	var holes := HoleLibrary.new(PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY]))
	var biomes := BiomeLibrary.new(PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY]))

	assert_array(levels.ids()).is_not_empty()
	for id: StringName in levels.ids():
		var parsed: Parsed = levels.read(id)
		assert_str(parsed.error).override_failure_message(String(id)).is_empty()
		if parsed.value == null:
			continue
		var level: Level = parsed.value
		assert_array(holes.ids()).contains([level.hole])
		if not level.biome.is_empty():
			assert_array(biomes.ids()).contains([level.biome])
