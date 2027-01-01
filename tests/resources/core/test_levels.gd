extends GdUnitTestSuite
## The levels that ship with the game: every file reads, the hole and the biome it names are there,
## and so is a picture of the level as it is now. LVL-06, LVL-07, FRONT-07.

const HOW_TO_DRAW: String = (
	"The pictures in %s are not those of the levels as they are now. Run the game, pull the strip"
	+ " of Single Hole past every level, open the project in the editor and commit that folder."
)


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


func test_every_level_of_the_game_has_a_picture_of_how_it_is_now_and_no_other() -> void:
	var levels := LevelLibrary.new()
	var pictures := LevelPictureLibrary.new()
	# The ones of this device alone are not the game's.
	pictures.biomes = BiomeLibrary.new(PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY]))
	var expected: Array[String] = []
	for id: StringName in levels.ids():
		var level: Level = levels.read(id).value
		expected.append("%s.png" % pictures.id_of(level))

	# Asked of the folder: a library does not list a file whose name is no id.
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(LevelPictureLibrary.SHIPPED_DIRECTORY):
		if file.get_extension() == ImageStore.EXTENSION:
			found.append(file)

	(
		assert_array(found)
		. override_failure_message(HOW_TO_DRAW % LevelPictureLibrary.SHIPPED_DIRECTORY)
		. contains_exactly_in_any_order(expected)
	)
