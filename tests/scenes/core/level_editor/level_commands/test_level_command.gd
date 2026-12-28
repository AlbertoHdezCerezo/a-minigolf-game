extends GdUnitTestSuite
## LevelCommand: it makes its change on the level it is given. EDIT-03.


func test_a_command_makes_its_change_on_the_level() -> void:
	var level := LevelData.new()
	var command := LevelCommand.new(
		&"deepen", &"", func(changed: LevelData) -> void: changed.ground_depth += 1
	)
	var depth: int = level.ground_depth

	command.run(level)

	assert_str(command.name).is_equal("deepen")
	assert_int(level.ground_depth).is_equal(depth + 1)
