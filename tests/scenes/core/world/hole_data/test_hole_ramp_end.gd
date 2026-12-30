extends GdUnitTestSuite
## HoleRampEnd: the side of a rectangle of tiles a ramp joins: how long it is, its middle, the way
## out of it, and which other ends are the same. TILE-14.


func test_a_side_is_as_long_as_the_tiles_along_it_and_has_its_middle_on_the_edge(
	side: int,
	length: int,
	middle: Vector2,
	_test_parameters := [
		[GridSide.NORTH, 2, Vector2(1.5, 0.5)],
		[GridSide.EAST, 3, Vector2(2.5, 2.0)],
		[GridSide.SOUTH, 2, Vector2(1.5, 3.5)],
		[GridSide.WEST, 3, Vector2(0.5, 2.0)],
	]
) -> void:
	# Two tiles wide and three deep.
	var end := HoleRampEnd.new(0, Rect2i(1, 1, 2, 3), side)

	assert_int(end.length()).is_equal(length)
	assert_vector(end.middle()).is_equal_approx(middle, Vector2.ONE * 0.0001)


func test_the_way_out_goes_across_the_joined_side() -> void:
	var end := HoleRampEnd.new(0, Rect2i(1, 1, 2, 3), GridSide.NORTH)

	assert_vector(end.outward()).is_equal(Vector2.UP)


func test_an_end_is_the_same_only_on_the_same_side_of_the_same_tiles_of_the_same_layer() -> void:
	var end := HoleRampEnd.new(2, Rect2i(4, 5, 1, 2), GridSide.WEST)

	assert_bool(end.equals(HoleRampEnd.new(2, Rect2i(4, 5, 1, 2), GridSide.WEST))).is_true()
	assert_bool(end.equals(HoleRampEnd.new(3, Rect2i(4, 5, 1, 2), GridSide.WEST))).is_false()
	assert_bool(end.equals(HoleRampEnd.new(2, Rect2i(4, 5, 2, 2), GridSide.WEST))).is_false()
	assert_bool(end.equals(HoleRampEnd.new(2, Rect2i(4, 5, 1, 2), GridSide.EAST))).is_false()
	assert_bool(end.equals(null)).is_false()
