extends GdUnitTestSuite
## LevelCommand: it makes its change on the level it is given. EDIT-03.


func test_a_command_makes_its_change_on_the_level() -> void:
	var hole := HoleData.new()
	var command := LevelCommand.new(
		&"deepen", &"", func(changed: HoleData) -> void: changed.ground_depth += 1
	)
	var depth: int = hole.ground_depth

	command.run(hole)

	assert_str(command.name).is_equal("deepen")
	assert_int(hole.ground_depth).is_equal(depth + 1)
