extends GdUnitTestSuite
## HoleRampShape: a flexible ramp as sections from one side of tiles to another: it starts and
## ends on those sides, as wide as it is told, climbs from one layer to the other evenly or
## eased, bends more with more curve, and never folds over itself. TILE-14.

const TILE: float = 0.25
const STEP: float = 0.0625
const TOLERANCE: float = 0.0001

var _grid: CourseGridData = CourseGridData.new()


func test_it_starts_and_ends_on_the_sides_it_joins() -> void:
	var shape := HoleRampShape.new(_bend(), _grid)

	# From the east side of the tile (2, 0): the edge is at x = 2.5 tiles, left is north.
	assert_vector(shape.centres[0]).is_equal_approx(Vector3(2.5 * TILE, 0.0, 0.0), _within())
	assert_vector(shape.lefts[0]).is_equal_approx(Vector3(2.5 * TILE, 0.0, -0.5 * TILE), _within())
	assert_vector(shape.rights[0]).is_equal_approx(Vector3(2.5 * TILE, 0.0, 0.5 * TILE), _within())
	# Onto the north side of the tile (6, 4), four steps up: walking south, left is east.
	var last: int = HoleRampShape.SEGMENTS
	var top: float = 4.0 * STEP
	assert_int(shape.centres.size()).is_equal(HoleRampShape.SEGMENTS + 1)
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
	var ramp: HoleRamp = _straight(0.0, 0.5)

	var shape := HoleRampShape.new(ramp, _grid)

	for section: int in shape.centres.size():
		assert_float(shape.lefts[section].distance_to(shape.rights[section])).is_equal_approx(
			0.5 * TILE, TOLERANCE
		)
		assert_float(shape.lefts[section].y).is_equal(shape.rights[section].y)


func test_an_even_slope_climbs_the_same_everywhere() -> void:
	var shape := HoleRampShape.new(_straight(), _grid)

	var half: int = HoleRampShape.SEGMENTS / 2
	assert_float(shape.centres[half].y).is_equal_approx(2.0 * STEP, TOLERANCE)
	assert_float(shape.centres[1].y - shape.centres[0].y).is_equal_approx(
		4.0 * STEP / HoleRampShape.SEGMENTS, TOLERANCE
	)


func test_an_eased_slope_is_level_at_both_ends_and_steepest_half_way() -> void:
	var ramp: HoleRamp = _straight(1.0)

	var shape := HoleRampShape.new(ramp, _grid)

	var even: float = 4.0 * STEP / HoleRampShape.SEGMENTS
	var half: int = HoleRampShape.SEGMENTS / 2
	assert_float(shape.centres[1].y - shape.centres[0].y).is_less(even * 0.25)
	assert_float(shape.centres[half + 1].y - shape.centres[half].y).is_greater(even * 1.3)
	assert_float(shape.centres[half].y).is_equal_approx(2.0 * STEP, TOLERANCE)
	assert_float(shape.centres[HoleRampShape.SEGMENTS].y).is_equal_approx(4.0 * STEP, TOLERANCE)


func test_without_curve_it_runs_straight_and_with_more_it_leaves_its_sides_further() -> void:
	var straight := HoleRampShape.new(_bend(0.0), _grid)
	var bent := HoleRampShape.new(_bend(0.9), _grid)

	# Half way, a straight run is half way between the two sides; a bent one has gone on
	# east out of the first side, and not yet as far south.
	var half: int = HoleRampShape.SEGMENTS / 2
	var middle: Vector3 = (straight.centres[0] + straight.centres[HoleRampShape.SEGMENTS]) * 0.5
	assert_vector(straight.centres[half]).is_equal_approx(middle, _within())
	assert_float(bent.centres[half].x).is_greater(middle.x + 0.5 * TILE)
	assert_float(bent.centres[half].z).is_less(middle.z - 0.5 * TILE)


func test_the_inside_of_a_tight_bend_turns_round_a_point_and_never_runs_backwards() -> void:
	# Back to the side beside the one it left: a hairpin three tiles wide.
	var ramp := HoleRamp.new(
		HoleRampEnd.new(0, Rect2i(0, 0, 1, 3), GridSide.EAST),
		HoleRampEnd.new(2, Rect2i(0, 3, 1, 3), GridSide.EAST),
		0.9,
		0.0,
		3.0
	)

	var shape := HoleRampShape.new(ramp, _grid)

	for section: int in range(1, HoleRampShape.SEGMENTS):
		var ahead: Vector3 = shape.centres[section] - shape.centres[section - 1]
		for edge: PackedVector3Array in [shape.lefts, shape.rights]:
			var step: Vector3 = edge[section] - edge[section - 1]
			assert_float(Vector2(step.x, step.z).dot(Vector2(ahead.x, ahead.z))).is_greater_equal(
				0.0
			)
			# Where it stays in place it does not climb either: no step across the floor.
			if Vector2(step.x, step.z).length() < TOLERANCE:
				assert_float(step.y).is_equal(0.0)


## East out of the tile (2, 0), then south onto the north side of the tile (6, 4), four
## steps up.
func _bend(curve: float = 0.5) -> HoleRamp:
	return HoleRamp.new(
		HoleRampEnd.new(0, Rect2i(2, 0, 1, 1), GridSide.EAST),
		HoleRampEnd.new(4, Rect2i(6, 4, 1, 1), GridSide.NORTH),
		curve
	)


## Straight east from the tile (2, 0) to the tile (7, 0), four steps up: four tiles long.
func _straight(slope: float = 0.0, width: float = 1.0) -> HoleRamp:
	return HoleRamp.new(
		HoleRampEnd.new(0, Rect2i(2, 0, 1, 1), GridSide.EAST),
		HoleRampEnd.new(4, Rect2i(7, 0, 1, 1), GridSide.WEST),
		0.5,
		slope,
		width
	)


func _within() -> Vector3:
	return Vector3.ONE * TOLERANCE
