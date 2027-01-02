extends GdUnitTestSuite
## LevelCommandLibrary: each command says what it does and makes that change, and the history
## takes every one of them back. EDIT-03, EDIT-19.

const CELL: Vector2i = Vector2i(1, 0)

var _hole: HoleData


func before_test() -> void:
	_hole = HoleData.new()
	_hole.add_layer(1)
	_hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"tee"))


func test_a_tile_is_placed_and_removed() -> void:
	LevelCommandLibrary.place_tile(1, CELL, HoleTile.new(&"cup")).run(_hole)
	assert_str(_hole.tile_at(1, CELL).tile).is_equal("cup")

	LevelCommandLibrary.remove_tile(1, CELL).run(_hole)
	assert_object(_hole.tile_at(1, CELL)).is_null()


func test_the_walls_of_a_tile_are_set() -> void:
	LevelCommandLibrary.set_walls(0, Vector2i.ZERO, GridSide.EAST).run(_hole)

	assert_int(_hole.tile_at(0, Vector2i.ZERO).walls).is_equal(GridSide.EAST)


func test_the_ground_is_left_out_and_its_depth_set() -> void:
	LevelCommandLibrary.set_ground(CELL, false).run(_hole)
	LevelCommandLibrary.set_ground_depth(3).run(_hole)

	assert_bool(_hole.has_ground(CELL)).is_false()
	assert_int(_hole.ground_depth).is_equal(3)


func test_a_ramp_is_added_and_removed() -> void:
	var low := HoleRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.EAST)
	var ramp := HoleRamp.new(low, HoleRampEnd.new(1, Rect2i(3, 0, 1, 1), GridSide.WEST))

	LevelCommandLibrary.add_ramp(ramp).run(_hole)
	assert_array(_hole.ramps).is_equal([ramp])

	LevelCommandLibrary.remove_ramp(0).run(_hole)
	assert_array(_hole.ramps).is_empty()


func test_the_level_is_moved() -> void:
	LevelCommandLibrary.move_level(CELL).run(_hole)

	assert_array(_hole.layers[0].tiles.keys()).is_equal([CELL])


func test_layers_are_added_moved_and_removed() -> void:
	LevelCommandLibrary.add_layer(0).run(_hole)
	assert_object(_hole.tile_at(1, Vector2i.ZERO)).is_not_null()

	LevelCommandLibrary.move_layer(1, 2).run(_hole)
	assert_object(_hole.tile_at(2, Vector2i.ZERO)).is_not_null()

	LevelCommandLibrary.remove_layer(2).run(_hole)
	assert_int(_hole.layers.size()).is_equal(2)
	assert_object(_hole.tile_at(1, Vector2i.ZERO)).is_null()


func test_the_level_is_renamed_and_its_biome_changed() -> void:
	LevelCommandLibrary.rename_level("Stair").run(_hole)
	LevelCommandLibrary.set_biome(&"rose_terrace").run(_hole)

	assert_str(_hole.name).is_equal("Stair")
	assert_str(_hole.biome).is_equal("rose_terrace")


func test_every_command_says_what_it_does() -> void:
	var names: Array[String] = []
	for command: LevelCommand in _one_of_each():
		names.append(command.name)
		assert_str(command.description).is_equal("editor.commands.%s" % command.name)

	(
		assert_array(names)
		. is_equal(
			[
				"place_tile",
				"remove_tile",
				"set_walls",
				"set_ground",
				"set_ground_depth",
				"move_level",
				"add_layer",
				"remove_layer",
				"move_layer",
				"rename_level",
				"set_biome",
			]
		)
	)


func test_every_command_is_undone_and_done_again() -> void:
	var before: HoleData = _hole.copy()
	var history := LevelEditHistory.new(_hole)

	for command: LevelCommand in _one_of_each():
		history.run(command)
		history.commit()
		var after: HoleData = _hole.copy()

		assert_object(history.command_to_undo()).is_same(command)
		history.undo()
		assert_bool(_hole.equals(before)).is_true()
		history.redo()
		assert_bool(_hole.equals(after)).is_true()
		history.undo()


func _one_of_each() -> Array[LevelCommand]:
	return [
		LevelCommandLibrary.place_tile(0, CELL, HoleTile.new(&"floor")),
		LevelCommandLibrary.remove_tile(0, Vector2i.ZERO),
		LevelCommandLibrary.set_walls(0, Vector2i.ZERO, GridSide.NORTH),
		LevelCommandLibrary.set_ground(CELL, false),
		LevelCommandLibrary.set_ground_depth(3),
		LevelCommandLibrary.move_level(CELL),
		LevelCommandLibrary.add_layer(1),
		LevelCommandLibrary.remove_layer(0),
		LevelCommandLibrary.move_layer(0, 1),
		LevelCommandLibrary.rename_level("Stair"),
		LevelCommandLibrary.set_biome(&"rose_terrace"),
	]
