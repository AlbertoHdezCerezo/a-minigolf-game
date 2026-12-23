extends GdUnitTestSuite
## OcclusionGrid: a line of sight is walked cell by cell and checked against the blocks on
## each: a higher block in the way cuts it, one behind, one too low, one the line climbs
## over or passes under does not, a slope is a slope, and what a point stands on is known.

const CELL: float = 0.25
## Half way between level and straight up, towards +z: the line a camera in front sees along.
const TOWARDS: Vector3 = Vector3(0.0, 0.70710678, 0.70710678)
## A ball of 4.2 cm standing on the ground, and its top.
const BALL: Vector3 = Vector3(0.0, 0.021, 0.0)
const BALL_TOP: float = 0.042
const STEP: float = 0.0625

var _grid: OcclusionGrid


func before_test() -> void:
	_grid = OcclusionGrid.new(CELL)


func test_a_cell_is_centred_on_its_place() -> void:
	assert_vector(_grid.cell_at(Vector3(0.12, 5.0, -0.12))).is_equal(Vector2i(0, 0))
	assert_vector(_grid.cell_at(Vector3(0.13, 5.0, -0.13))).is_equal(Vector2i(1, -1))
	assert_vector(_grid.cell_at(Vector3(-0.6, 0.0, 0.76))).is_equal(Vector2i(-2, 3))


func test_an_empty_grid_cuts_no_line() -> void:
	assert_bool(_grid.hides(BALL, TOWARDS, BALL_TOP)).is_false()


func test_a_higher_block_close_in_front_cuts_the_line() -> void:
	_add_box(_grid, Vector2i(0, 1), -1.0, STEP, 1)

	# One centimetre from the deck the line meets its side; a cell away it climbs over.
	assert_bool(_grid.hides(BALL + Vector3(0.0, 0.0, 0.115), TOWARDS, BALL_TOP)).is_true()
	assert_bool(_grid.hides(BALL, TOWARDS, BALL_TOP)).is_false()


func test_a_tall_block_cuts_the_line_from_cells_away() -> void:
	_add_box(_grid, Vector2i(0, 3), -1.0, 2.0, 1)

	assert_bool(_grid.hides(BALL, TOWARDS, BALL_TOP)).is_true()


func test_a_block_behind_or_beside_the_line_does_not_cut_it() -> void:
	_add_box(_grid, Vector2i(0, -1), -1.0, 2.0, 1)
	_add_box(_grid, Vector2i(1, 2), -1.0, 2.0, 2)
	_add_box(_grid, Vector2i(-1, 0), -1.0, 2.0, 3)

	assert_bool(_grid.hides(BALL, TOWARDS, BALL_TOP)).is_false()


func test_a_block_no_higher_than_the_ball_does_not_cut_the_line() -> void:
	# The floor the ball rolls on goes on, with a kerb lower than the ball's top.
	_add_box(_grid, Vector2i(0, 1), -1.0, 0.0, 1)
	_grid.add_rim(_cell_area(Vector2i(0, 1)), 0.034, 1)

	assert_bool(_grid.hides(BALL + Vector3(0.0, 0.0, 0.12), TOWARDS, BALL_TOP)).is_false()


func test_a_line_passes_under_a_deck_with_nothing_below_it() -> void:
	# A deck four steps up, one step thick, two cells away: the line is under it there.
	_add_box(_grid, Vector2i(0, 0), -1.0, 0.0, 1)
	_add_box(_grid, Vector2i(0, 3), 1.0 - STEP, 1.0, 2)
	assert_bool(_grid.hides(BALL, TOWARDS, BALL_TOP, 1)).is_false()

	# The same deck standing on the ground is in the way.
	_add_box(_grid, Vector2i(0, 3), -1.0, 1.0, 3)
	assert_bool(_grid.hides(BALL, TOWARDS, BALL_TOP, 1)).is_true()


func test_a_slope_is_checked_as_a_slope() -> void:
	# A ramp in front that climbs two steps towards the camera: low where the line enters
	# it, so the line is over it all the way. A flat block as high as its top is not.
	var low: float = 0.0
	var high: float = 2.0 * STEP
	_grid.add(
		Vector2i(0, 1),
		PackedFloat32Array([low, low, high, high]),
		PackedFloat32Array([-1.0, -1.0, -1.0, -1.0]),
		1
	)
	var near: Vector3 = BALL + Vector3(0.0, 0.0, 0.115)
	assert_bool(_grid.hides(near, TOWARDS, BALL_TOP)).is_false()

	_add_box(_grid, Vector2i(0, 1), -1.0, high, 2)
	assert_bool(_grid.hides(near, TOWARDS, BALL_TOP)).is_true()


func test_a_rim_stands_on_its_block_where_it_was_put() -> void:
	# A deck a little higher than the ball's top, far enough for the line to clear it: a
	# wall along its near side is in the way of a line that crosses it, not of one beside.
	var deck: float = BALL_TOP + 0.005
	_add_box(_grid, Vector2i(0, 1), -1.0, deck, 1)
	var near: Vector3 = BALL + Vector3(0.0, 0.0, 0.085)
	assert_bool(_grid.hides(near, TOWARDS, BALL_TOP)).is_false()

	_grid.add_rim(Rect2(0.0, 0.125, 0.125, 0.034), 0.034, 1)

	assert_bool(_grid.hides(near + Vector3(0.05, 0.0, 0.0), TOWARDS, BALL_TOP)).is_true()
	assert_bool(_grid.hides(near + Vector3(-0.05, 0.0, 0.0), TOWARDS, BALL_TOP)).is_false()


func test_a_rim_over_several_cells_stands_on_each_block_of_its_piece() -> void:
	# A tile two cells long with a wall along its far side, and another tile beside it.
	var deck: float = BALL_TOP + 0.005
	_add_box(_grid, Vector2i(0, 1), -1.0, deck, 1)
	_add_box(_grid, Vector2i(1, 1), -1.0, deck, 1)
	_add_box(_grid, Vector2i(2, 1), -1.0, deck, 2)

	_grid.add_rim(Rect2(-0.125, 0.341, 0.75, 0.034), 0.034, 1)

	# From just over the deck, a centimetre before the wall.
	var near := Vector3(0.0, 0.06, 0.33)
	assert_bool(_grid.hides(near, TOWARDS, BALL_TOP)).is_true()
	assert_bool(_grid.hides(near + Vector3(0.25, 0.0, 0.0), TOWARDS, BALL_TOP)).is_true()
	assert_bool(_grid.hides(near + Vector3(0.5, 0.0, 0.0), TOWARDS, BALL_TOP)).is_false()


func test_the_piece_a_point_stands_on_is_left_out_and_one_over_it_is_not() -> void:
	# The ball's own tile is two cells long and stands high on the second; a deck hangs
	# over the ball.
	_add_box(_grid, Vector2i(0, 0), -1.0, 0.0, 1)
	_add_box(_grid, Vector2i(0, 1), -1.0, 0.5, 1)
	assert_int(_grid.piece_under(BALL)).is_equal(1)
	assert_bool(_grid.hides(BALL, TOWARDS, BALL_TOP)).is_true()
	assert_bool(_grid.hides(BALL, TOWARDS, BALL_TOP, 1)).is_false()

	_add_box(_grid, Vector2i(0, 0), 0.1, 0.1 + STEP, 2)
	assert_int(_grid.piece_under(BALL)).is_equal(1)
	assert_bool(_grid.hides(BALL, TOWARDS, BALL_TOP, 1)).is_true()


func test_a_point_stands_on_the_highest_block_under_it() -> void:
	_add_box(_grid, Vector2i(2, 0), -1.0, 0.0, 1)
	_add_box(_grid, Vector2i(2, 0), 0.5 - STEP, 0.5, 2)

	assert_int(_grid.piece_under(Vector3(0.5, 0.021, 0.0))).is_equal(1)
	assert_int(_grid.piece_under(Vector3(0.5, 0.521, 0.0))).is_equal(2)
	assert_int(_grid.piece_under(Vector3(0.5, -2.0, 0.0))).is_equal(OcclusionGrid.NO_PIECE)
	assert_int(_grid.piece_under(Vector3(3.0, 1.0, 0.0))).is_equal(OcclusionGrid.NO_PIECE)


@warning_ignore("unused_parameter")
func test_a_line_across_the_grid_crosses_the_cells_on_its_way_whichever_way_it_goes(
	east: int,
	south: int,
	start: Vector2i,
	_test_parameters := [
		[1, 1, Vector2i(0, 0)],
		[-1, 1, Vector2i(0, 0)],
		[1, -1, Vector2i(0, 0)],
		[-1, -1, Vector2i(0, 0)],
		# From a cell on the far side of the origin.
		[1, 1, Vector2i(-3, -2)],
		[-1, -1, Vector2i(-3, -2)],
		[-1, 1, Vector2i(2, -4)],
	]
) -> void:
	# Two cells along x for each cell along z: from its cell the line crosses the next one
	# along x, then the two beyond that one along z, and never the one straight along z
	# nor the one two along x.
	var step := Vector2i(east, south)
	var from := Vector3(start.x * CELL, BALL.y, start.y * CELL)
	var towards: Vector3 = Vector3(2.0 * east, 2.0, south).normalized()
	_add_box(_grid, start + Vector2i(0, 1) * step, -1.0, 9.0, 1)
	_add_box(_grid, start + Vector2i(2, 0) * step, -1.0, 9.0, 2)
	assert_bool(_grid.hides(from, towards, BALL_TOP)).is_false()

	_add_box(_grid, start + Vector2i(2, 1) * step, -1.0, 9.0, 3)
	assert_bool(_grid.hides(from, towards, BALL_TOP)).is_true()


func test_a_line_from_the_border_of_two_cells_meets_what_is_on_its_way() -> void:
	# On the line between the cells (0, 0) and (1, 0), heading east and a little south.
	var from := Vector3(CELL * 0.5, BALL.y, 0.0)
	var towards: Vector3 = Vector3(2.0, 2.0, 0.2).normalized()
	_add_box(_grid, Vector2i(3, 0), -1.0, 9.0, 1)

	assert_bool(_grid.hides(from, towards, BALL_TOP)).is_true()
	assert_bool(_grid.hides(from, towards * Vector3(-1, 1, 1), BALL_TOP)).is_false()


func test_a_line_from_far_outside_the_grid_still_reaches_it() -> void:
	_add_box(_grid, Vector2i(0, 0), -1.0, 9.0, 1)
	var from := Vector3(-40.0 * CELL, BALL.y, 0.0)

	assert_bool(_grid.hides(from, Vector3(1.0, 0.2, 0.0).normalized(), BALL_TOP)).is_true()


func test_a_kerb_of_the_floor_that_is_looked_at_is_never_in_the_way() -> void:
	# The next tile stands a little higher, not over the ball's top, and its wall does
	# reach over it: a kerb of the floor the ball rolls on.
	_add_box(_grid, Vector2i(0, 0), -1.0, 0.0, 1)
	_add_box(_grid, Vector2i(0, 1), -1.0, 0.02, 2)
	_grid.add_rim(_cell_area(Vector2i(0, 1)), 0.034, 2)
	var near: Vector3 = BALL + Vector3(0.0, 0.0, 0.085)
	assert_bool(_grid.hides(near, TOWARDS, BALL_TOP, 1)).is_false()

	# The same wall on a floor higher than the ball's top is in the way.
	_add_box(_grid, Vector2i(1, 1), -1.0, BALL_TOP + 0.005, 3)
	_grid.add_rim(_cell_area(Vector2i(1, 1)), 0.034, 3)
	assert_bool(_grid.hides(near + Vector3(0.25, 0.0, 0.0), TOWARDS, BALL_TOP, 1)).is_true()


func test_a_line_flatter_than_a_slope_is_cut_where_it_goes_into_it() -> void:
	# A ramp on the next cell that climbs half a metre away from the line's start, and a
	# line that climbs less: it goes in through the ramp's top and stays inside.
	_grid.add(
		Vector2i(1, 0),
		PackedFloat32Array([0.0, 0.5, 0.5, 0.0]),
		PackedFloat32Array([-1.0, -1.0, -1.0, -1.0]),
		1
	)
	var towards: Vector3 = Vector3(1.0, 0.27, 0.0).normalized()
	var from := Vector3(0.0, 0.021, 0.0)

	# The line is inside the ramp up to where it leaves the cell, about 0.12 high.
	assert_bool(_grid.hides(from, towards, 0.085)).is_true()
	assert_bool(_grid.hides(from, towards, 0.2)).is_false()


func test_a_line_that_drops_out_of_a_sloping_underside_is_cut_only_up_to_there() -> void:
	# A slab one step thick with the same slope: the line starts over its low end, inside
	# it, and leaves through its underside as the slab climbs away.
	_grid.add(
		Vector2i(1, 0),
		PackedFloat32Array([0.0, 0.5, 0.5, 0.0]),
		PackedFloat32Array([-STEP, 0.5 - STEP, 0.5 - STEP, -STEP]),
		1
	)
	var towards: Vector3 = Vector3(1.0, 0.27, 0.0).normalized()
	var from := Vector3(0.13, 0.005, 0.0)

	assert_bool(_grid.hides(from, towards, 0.0)).is_true()
	assert_bool(_grid.hides(from, towards, 0.08)).is_false()


func test_a_line_straight_up_meets_only_what_is_over_it() -> void:
	_add_box(_grid, Vector2i(0, 1), -1.0, 9.0, 1)
	assert_bool(_grid.hides(BALL, Vector3.UP, BALL_TOP)).is_false()

	_add_box(_grid, Vector2i(0, 0), 0.5, 0.6, 2)
	assert_bool(_grid.hides(BALL, Vector3.UP, BALL_TOP)).is_true()


# The ground [param cell] covers.
func _cell_area(cell: Vector2i) -> Rect2:
	return Rect2((Vector2(cell) - Vector2.ONE * 0.5) * CELL, Vector2.ONE * CELL)


# Puts a flat block on [param cell] of [param grid], from [param bottom] up to [param top].
func _add_box(grid: OcclusionGrid, cell: Vector2i, bottom: float, top: float, piece: int) -> void:
	grid.add(
		cell,
		PackedFloat32Array([top, top, top, top]),
		PackedFloat32Array([bottom, bottom, bottom, bottom]),
		piece
	)
