extends GdUnitTestSuite
## GridSide: the sides of a cell turn clockwise with their tile, have an opposite, a neighbour
## cell and a name in level files.


func test_one_turn_takes_the_east_side_to_the_south() -> void:
	assert_int(GridSide.rotated(GridSide.EAST, 1)).is_equal(GridSide.SOUTH)


func test_a_set_of_sides_turns_as_a_whole() -> void:
	var lane: int = GridSide.NORTH | GridSide.SOUTH

	assert_int(GridSide.rotated(lane, 1)).is_equal(GridSide.EAST | GridSide.WEST)


func test_four_turns_change_nothing() -> void:
	var corner: int = GridSide.SOUTH | GridSide.WEST

	assert_int(GridSide.rotated(corner, 4)).is_equal(corner)


func test_a_turn_backwards_undoes_a_turn() -> void:
	assert_int(GridSide.rotated(GridSide.NORTH, -1)).is_equal(GridSide.WEST)


func test_the_opposite_of_north_is_south() -> void:
	assert_int(GridSide.opposite(GridSide.NORTH)).is_equal(GridSide.SOUTH)


func test_the_neighbour_to_the_north_is_one_step_towards_minus_z() -> void:
	assert_vector(GridSide.offset(GridSide.NORTH)).is_equal(Vector2i(0, -1))


func test_a_cell_to_the_east_of_the_anchor_turns_to_its_south() -> void:
	assert_vector(GridSide.rotated_cell(Vector2i(1, 0), 1)).is_equal(Vector2i(0, 1))


func test_a_cell_turns_back_after_four_turns() -> void:
	assert_vector(GridSide.rotated_cell(Vector2i(2, 1), 4)).is_equal(Vector2i(2, 1))


func test_every_side_is_found_again_by_its_name() -> void:
	for side: int in GridSide.SIDES:
		assert_int(GridSide.from_name(GridSide.name_of(side))).is_equal(side)


func test_an_unknown_name_is_no_side() -> void:
	assert_int(GridSide.from_name("up")).is_equal(0)


func test_a_set_of_sides_is_named_clockwise_from_the_north() -> void:
	var names: PackedStringArray = GridSide.names_of(GridSide.WEST | GridSide.NORTH)

	assert_array(names).is_equal(PackedStringArray(["north", "west"]))


func test_turning_ignores_what_is_not_a_side() -> void:
	assert_int(GridSide.rotated(16 | GridSide.NORTH, 0)).is_equal(GridSide.NORTH)
