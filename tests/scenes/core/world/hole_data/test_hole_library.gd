extends GdUnitTestSuite
## HoleLibrary: the holes that ship with the game are read by their id, and a hole is
## saved under its name, or as untitled when it has none. What any library does with its
## files is tested with FileLibrary. EDIT-15, ARC-22.


func test_the_holes_of_the_game_are_in_it() -> void:
	var library := HoleLibrary.new(PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY]))

	var parsed: Parsed = library.read(&"tower_stair")

	assert_str(parsed.error).is_empty()
	var hole: HoleData = parsed.value
	assert_str(hole.name).is_equal("Tower Stair")


func test_a_hole_is_known_by_its_name() -> void:
	var library := HoleLibrary.new(PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY]))

	assert_str(library.id_for("Windmill", &"")).is_equal("windmill")
	assert_str(library.id_for("", &"")).is_equal(HoleLibrary.UNTITLED)
	assert_str(library.id_for("Tower Stair", &"")).is_equal("tower_stair_2")
	assert_str(library.id_for("Tower Stair", &"tower_stair")).is_equal("tower_stair")
