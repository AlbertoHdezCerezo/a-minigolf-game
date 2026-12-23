extends GdUnitTestSuite
## RampShape: a flexible ramp as sections from one side of tiles to another: it starts and
## ends on those sides, as wide as it is told, climbs from one layer to the other evenly or
## eased, bends more with more curve, and never folds over itself.

const TILE: float = 0.25
const STEP: float = 0.0625
const TOLERANCE: float = 0.0001

var _grid: CourseGridData = CourseGridData.new()


func test_it_starts_and_ends_on_the_sides_it_joins() -> void:
	var shape := RampShape.new(_bend(), _grid)

	# From the east side of the tile (2, 0): the edge is at x = 2.5 tiles, left is north.
	assert_vector(shape.centres[0]).is_equal_approx(Vector3(2.5 * TILE, 0.0, 0.0), _within())
	assert_vector(shape.lefts[0]).is_equal_approx(Vector3(2.5 * TILE, 0.0, -0.5 * TILE), _within())
	assert_vector(shape.rights[0]).is_equal_approx(Vector3(2.5 * TILE, 0.0, 0.5 * TILE), _within())
	# Onto the north side of the tile (6, 4), four steps up: walking south, left is east.
	var last: int = RampShape.SEGMENTS
	var top: float = 4.0 * STEP
	assert_int(shape.centres.size()).is_equal(RampShape.SEGMENTS + 1)
	assert_vector(shape.centres[last]).is_equal_approx(
		Vector3(6 * TILE, top, 3.5 * TILE), _within()
	)
	assert_vector(shape.lefts[last]).is_equal_approx(
		Vector3(6.5 * TILE, top, 3.5 * TILE), _within()
	)
	assert_vector(shape.rights[last]).is_equal_approx(
		Vector3(5.5 * TILE, top, 3.5 * TILE), _within()
	)


func test_it_is_as_wide_as_the_ramp_all_the_way_on_a_straight_run() -> void:
	var ramp: LevelRamp = _straight()
	ramp.width = 0.5

	var shape := RampShape.new(ramp, _grid)

	for section: int in shape.centres.size():
		assert_float(shape.lefts[section].distance_to(shape.rights[section])).is_equal_approx(
			0.5 * TILE, TOLERANCE
		)
		assert_float(shape.lefts[section].y).is_equal(shape.rights[section].y)


func test_an_even_slope_climbs_the_same_everywhere() -> void:
	var shape := RampShape.new(_straight(), _grid)

	var half: int = RampShape.SEGMENTS / 2
	assert_float(shape.centres[half].y).is_equal_approx(2.0 * STEP, TOLERANCE)
	assert_float(shape.centres[1].y - shape.centres[0].y).is_equal_approx(
		4.0 * STEP / RampShape.SEGMENTS, TOLERANCE
	)


func test_an_eased_slope_is_level_at_both_ends_and_steepest_half_way() -> void:
	var ramp: LevelRamp = _straight()
	ramp.slope = 1.0

	var shape := RampShape.new(ramp, _grid)

	var even: float = 4.0 * STEP / RampShape.SEGMENTS
	var half: int = RampShape.SEGMENTS / 2
	assert_float(shape.centres[1].y - shape.centres[0].y).is_less(even * 0.25)
	assert_float(shape.centres[half + 1].y - shape.centres[half].y).is_greater(even * 1.3)
	assert_float(shape.centres[half].y).is_equal_approx(2.0 * STEP, TOLERANCE)
	assert_float(shape.centres[RampShape.SEGMENTS].y).is_equal_approx(4.0 * STEP, TOLERANCE)


func test_without_curve_it_runs_straight_and_with_more_it_leaves_its_sides_further() -> void:
	var ramp: LevelRamp = _bend()
	ramp.curve = 0.0
	var straight := RampShape.new(ramp, _grid)
	ramp.curve = 0.9
	var bent := RampShape.new(ramp, _grid)

	# Half way, a straight run is half way between the two sides; a bent one has gone on
	# east out of the first side, and not yet as far south.
	var half: int = RampShape.SEGMENTS / 2
	var middle: Vector3 = (straight.centres[0] + straight.centres[RampShape.SEGMENTS]) * 0.5
	assert_vector(straight.centres[half]).is_equal_approx(middle, _within())
	assert_float(bent.centres[half].x).is_greater(middle.x + 0.5 * TILE)
	assert_float(bent.centres[half].z).is_less(middle.z - 0.5 * TILE)


func test_the_height_beside_it_is_that_of_its_nearest_point() -> void:
	var shape := RampShape.new(_straight(), _grid)

	# The run is four tiles long from x = 2.5 tiles: half way is at 4.5 tiles.
	assert_float(shape.height_at(Vector2(4.5 * TILE, 0.0))).is_equal_approx(2.0 * STEP, TOLERANCE)
	assert_float(shape.height_at(Vector2(4.5 * TILE, TILE))).is_equal_approx(2.0 * STEP, TOLERANCE)
	assert_float(shape.height_at(Vector2(0.0, 0.0))).is_equal_approx(0.0, TOLERANCE)
	assert_float(shape.height_at(Vector2(9.0 * TILE, 0.0))).is_equal_approx(4.0 * STEP, TOLERANCE)


func test_the_inside_of_a_tight_bend_turns_round_a_point_and_never_runs_backwards() -> void:
	# Back to the side beside the one it left: a hairpin three tiles wide.
	var ramp := LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(0, 0, 1, 3), GridSide.EAST),
		LevelRampEnd.new(2, Rect2i(0, 3, 1, 3), GridSide.EAST)
	)
	ramp.width = 3.0
	ramp.curve = 0.9

	var shape := RampShape.new(ramp, _grid)

	for section: int in range(1, RampShape.SEGMENTS):
		var ahead: Vector3 = shape.centres[section] - shape.centres[section - 1]
		for edge: PackedVector3Array in [shape.lefts, shape.rights]:
			var step: Vector3 = edge[section] - edge[section - 1]
			assert_float(Vector2(step.x, step.z).dot(Vector2(ahead.x, ahead.z))).is_greater_equal(
				0.0
			)
			# Where it stays in place it does not climb either: no step across the floor.
			if Vector2(step.x, step.z).length() < TOLERANCE:
				assert_float(step.y).is_equal(0.0)


func test_the_ground_under_a_piece_is_its_four_corners() -> void:
	# Without curve the pieces of a straight run are all as long.
	var ramp: LevelRamp = _straight()
	ramp.curve = 0.0
	var shape := RampShape.new(ramp, _grid)

	var outline: PackedVector2Array = shape.outline(0)

	var length: float = 4.0 * TILE / RampShape.SEGMENTS
	assert_array(outline).has_size(4)
	assert_vector(outline[0]).is_equal_approx(
		Vector2(2.5 * TILE, -0.5 * TILE), Vector2.ONE * 0.0001
	)
	assert_vector(outline[2]).is_equal_approx(
		Vector2(2.5 * TILE + length, 0.5 * TILE), Vector2.ONE * 0.0001
	)


## East out of the tile (2, 0), then south onto the north side of the tile (6, 4), four
## steps up.
func _bend() -> LevelRamp:
	return LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(2, 0, 1, 1), GridSide.EAST),
		LevelRampEnd.new(4, Rect2i(6, 4, 1, 1), GridSide.NORTH)
	)


## Straight east from the tile (2, 0) to the tile (7, 0), four steps up: four tiles long.
func _straight() -> LevelRamp:
	return LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(2, 0, 1, 1), GridSide.EAST),
		LevelRampEnd.new(4, Rect2i(7, 0, 1, 1), GridSide.WEST)
	)


func _within() -> Vector3:
	return Vector3.ONE * TOLERANCE
