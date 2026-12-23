extends GdUnitTestSuite
## LevelRampEnd: the side of a rectangle of tiles a ramp joins: its middle, the way out
## across it, how long it is and the cells beyond it.

@warning_ignore("unused_parameter")
func test_the_middle_of_a_side_and_the_way_out_across_it(
	cells: Rect2i,
	side: int,
	middle: Vector2,
	outward: Vector2,
	_test_parameters := [
		[Rect2i(2, 1, 1, 1), GridSide.NORTH, Vector2(2.0, 0.5), Vector2(0, -1)],
		[Rect2i(2, 1, 1, 1), GridSide.EAST, Vector2(2.5, 1.0), Vector2(1, 0)],
		[Rect2i(2, 1, 1, 1), GridSide.SOUTH, Vector2(2.0, 1.5), Vector2(0, 1)],
		[Rect2i(2, 1, 1, 1), GridSide.WEST, Vector2(1.5, 1.0), Vector2(-1, 0)],
		# Two tiles wide and three deep: the middle of a side is between tiles.
		[Rect2i(-2, 0, 2, 3), GridSide.NORTH, Vector2(-1.5, -0.5), Vector2(0, -1)],
		[Rect2i(-2, 0, 2, 3), GridSide.EAST, Vector2(-0.5, 1.0), Vector2(1, 0)],
	]
) -> void:
	var end := LevelRampEnd.new(3, cells, side)

	assert_vector(end.middle()).is_equal_approx(middle, Vector2.ONE * 0.0001)
	assert_vector(end.outward()).is_equal(outward)


func test_a_side_is_as_long_as_the_tiles_along_it() -> void:
	var cells := Rect2i(0, 0, 2, 3)

	assert_int(LevelRampEnd.new(0, cells, GridSide.NORTH).length()).is_equal(2)
	assert_int(LevelRampEnd.new(0, cells, GridSide.SOUTH).length()).is_equal(2)
	assert_int(LevelRampEnd.new(0, cells, GridSide.EAST).length()).is_equal(3)
	assert_int(LevelRampEnd.new(0, cells, GridSide.WEST).length()).is_equal(3)


func test_the_cells_beyond_a_side_are_the_row_just_across_it() -> void:
	var cells := Rect2i(1, 1, 2, 3)

	assert_that(LevelRampEnd.new(0, cells, GridSide.NORTH).cells_beyond()).is_equal(
		Rect2i(1, 0, 2, 1)
	)
	assert_that(LevelRampEnd.new(0, cells, GridSide.SOUTH).cells_beyond()).is_equal(
		Rect2i(1, 4, 2, 1)
	)
	assert_that(LevelRampEnd.new(0, cells, GridSide.EAST).cells_beyond()).is_equal(
		Rect2i(3, 1, 1, 3)
	)
	assert_that(LevelRampEnd.new(0, cells, GridSide.WEST).cells_beyond()).is_equal(
		Rect2i(0, 1, 1, 3)
	)


func test_the_tiles_along_a_side_are_the_row_just_inside_it() -> void:
	var cells := Rect2i(1, 1, 2, 3)

	assert_that(LevelRampEnd.new(0, cells, GridSide.NORTH).side_cells()).is_equal(
		Rect2i(1, 1, 2, 1)
	)
	assert_that(LevelRampEnd.new(0, cells, GridSide.SOUTH).side_cells()).is_equal(
		Rect2i(1, 3, 2, 1)
	)
	assert_that(LevelRampEnd.new(0, cells, GridSide.EAST).side_cells()).is_equal(Rect2i(2, 1, 1, 3))
	assert_that(LevelRampEnd.new(0, cells, GridSide.WEST).side_cells()).is_equal(Rect2i(1, 1, 1, 3))


func test_a_copy_is_the_same_end_and_another_object() -> void:
	var end := LevelRampEnd.new(2, Rect2i(4, 5, 1, 2), GridSide.WEST)

	var copy: LevelRampEnd = end.duplicate()

	assert_bool(copy.equals(end)).is_true()
	assert_object(copy).is_not_same(end)
	copy.layer = 3
	assert_bool(copy.equals(end)).is_false()
	assert_bool(end.equals(null)).is_false()
