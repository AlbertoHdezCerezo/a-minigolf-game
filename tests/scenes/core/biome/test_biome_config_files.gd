extends GdUnitTestSuite
## The biome resources of the game: each one loads as a BiomeConfig with its six parts.
## ARC-04, ART-01.

const BIOMES_FOLDER: String = "res://resources/core/biomes/"
const PARTS: Array[StringName] = [&"sky", &"ambient", &"depth", &"sun", &"palette", &"fog"]


func test_every_biome_file_loads_with_its_six_parts() -> void:
	var files: PackedStringArray = ResourceLoader.list_directory(BIOMES_FOLDER)

	assert_array(files).is_not_empty()
	for file: String in files:
		# The biomes of the game are JSON files (see BiomeLibrary); a resource here is one a
		# scene shows in the editor.
		if file.get_extension() != "tres":
			continue
		var biome: BiomeConfig = load(BIOMES_FOLDER + file) as BiomeConfig
		(
			assert_object(biome)
			. override_failure_message("%s is not a BiomeConfig" % file)
			. is_not_null()
		)
		if biome == null:
			continue
		for part: StringName in PARTS:
			(
				assert_object(biome.get(part))
				. override_failure_message("%s has no %s" % [file, part])
				. is_not_null()
			)
