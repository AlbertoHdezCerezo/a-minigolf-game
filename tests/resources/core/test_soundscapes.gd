extends GdUnitTestSuite
## The soundscapes that ship with the game: every file reads, and so do the sounds it names.
## SND-01, ARC-36.

const DIRECTORY: String = "res://resources/core/soundscapes"


func test_every_soundscape_of_the_game_reads() -> void:
	var library := FileLibrary.new(Soundscape.store, PackedStringArray([DIRECTORY]))

	assert_array(library.ids()).is_not_empty()
	for id: StringName in library.ids():
		assert_str(library.read(id).error).override_failure_message(String(id)).is_empty()


func test_every_soundscape_a_biome_names_is_there() -> void:
	var soundscapes := FileLibrary.new(Soundscape.store, PackedStringArray([DIRECTORY]))
	var biomes := BiomeLibrary.new([BiomeLibrary.SHIPPED_DIRECTORY])

	for id: StringName in biomes.ids():
		var biome: BiomeConfig = biomes.read(id).value
		if not biome.soundscape.is_empty():
			(
				assert_array(soundscapes.ids())
				. override_failure_message("%s names '%s'" % [id, biome.soundscape])
				. contains([biome.soundscape])
			)
