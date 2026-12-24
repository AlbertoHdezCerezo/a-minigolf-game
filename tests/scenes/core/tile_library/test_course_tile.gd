extends GdUnitTestSuite
## CourseTile: the edges that can carry a wall and the cells it covers turn with the tile.


func test_the_walled_edges_turn_with_the_tile() -> void:
	var ramp := CourseTile.new()
	ramp.wall_sides = GridSide.NORTH | GridSide.SOUTH

	assert_int(ramp.wall_sides_at(1)).is_equal(GridSide.EAST | GridSide.WEST)


func test_a_tile_of_one_cell_covers_the_cell_it_is_placed_on() -> void:
	var floor_tile := CourseTile.new()

	assert_array(floor_tile.cells_at(3)).contains_exactly([Vector2i.ZERO])


func test_a_long_tile_runs_east_from_its_cell() -> void:
	var long_ramp := CourseTile.new()
	long_ramp.size = Vector2i(2, 1)

	assert_array(long_ramp.cells_at(0)).contains_exactly([Vector2i(0, 0), Vector2i(1, 0)])


func test_a_long_tile_turned_once_runs_south() -> void:
	var long_ramp := CourseTile.new()
	long_ramp.size = Vector2i(2, 1)

	assert_array(long_ramp.cells_at(1)).contains_exactly([Vector2i(0, 0), Vector2i(0, 1)])
