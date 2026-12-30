extends GdUnitTestSuite
## HoleRampPiece: a stretch of a flexible ramp knows how high its floor is, what it covers, the
## cell it is over, and where the ramp joins tiles. TILE-14, SCN-07.

const TILE: float = 0.25
const STEP: float = 0.0625
const TOLERANCE: float = 0.0001

var _grid := CourseGridData.new()


func test_its_floor_is_as_high_as_the_ramp_is_there() -> void:
	# Four tiles long and four steps up, from x = 0.5 tiles.
	var pieces: Array[HoleRampPiece] = _pieces(_straight())

	for index: int in pieces.size():
		for share: float in [0.0, 0.3, 1.0]:
			var along: float = (index + share) / pieces.size()
			var place := Vector2((0.5 + 4.0 * along) * TILE, 0.4 * TILE * (share - 0.5))
			assert_float(pieces[index].floor_at(place)).is_equal_approx(
				4.0 * STEP * along, TOLERANCE
			)


func test_a_stretch_that_folds_on_a_tight_bend_has_its_floor_where_it_is(
	curve: float, width: float, _test_parameters := [[0.5, 1.0], [0.9, 1.0], [0.9, 0.5]]
) -> void:
	var low := HoleRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.EAST)
	var high := HoleRampEnd.new(4, Rect2i(1, 1, 1, 1), GridSide.NORTH)

	for piece: HoleRampPiece in _pieces(HoleRamp.new(low, high, curve, 0.0, width)):
		var shape: HoleRampShape = piece.shape
		var at: int = piece.section
		var corners: Array[Vector3] = [
			shape.lefts[at], shape.rights[at], shape.lefts[at + 1], shape.rights[at + 1]
		]
		var highest: float = maxf(corners[0].y, corners[3].y)
		highest = maxf(highest, maxf(corners[1].y, corners[2].y))
		# Its two triangles, as they are built.
		for triangle: Array in [corners.slice(0, 3), corners.slice(1, 4)]:
			var first: Vector3 = triangle[0]
			var second: Vector3 = triangle[1]
			var third: Vector3 = triangle[2]
			if (second - first).cross(third - first).length() < 0.00001:
				continue
			for point: Vector3 in [first, second, third, (first + second + third) / 3.0]:
				# Another part of the floor may lie over it there.
				var height: float = piece.floor_at(Vector2(point.x, point.z))
				assert_float(height).is_between(point.y - TOLERANCE, highest + TOLERANCE)
			var middle: Vector3 = (first + second + third) / 3.0
			assert_bool(piece.covers(Vector2(middle.x, middle.z))).is_true()


func test_a_ramp_of_no_length_still_has_a_height() -> void:
	var low := HoleRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.EAST)
	var high := HoleRampEnd.new(3, Rect2i(1, 0, 1, 1), GridSide.WEST)

	for piece: HoleRampPiece in _pieces(HoleRamp.new(low, high)):
		assert_bool(is_finite(piece.floor_at(Vector2(0.5 * TILE, 0.0)))).is_true()


func test_it_covers_its_own_stretch_only() -> void:
	var pieces: Array[HoleRampPiece] = _pieces(_straight())
	var half_way := Vector2(2.6 * TILE, 0.0)

	var covering: Array[HoleRampPiece] = pieces.filter(
		func(piece: HoleRampPiece) -> bool: return piece.covers(half_way)
	)

	assert_array(covering).has_size(1)
	assert_int(covering[0].section).is_equal(8)
	assert_array(covering[0].cells).is_equal([Vector2i(3, 0)])


func test_only_the_first_and_the_last_join_tiles() -> void:
	var ramp: HoleRamp = _straight()
	var pieces: Array[HoleRampPiece] = _pieces(ramp)

	assert_object(pieces[0].end).is_same(ramp.from)
	assert_float(pieces[0].join()[0].x).is_equal_approx(0.5 * TILE, TOLERANCE)
	assert_object(pieces[1].end).is_null()
	assert_object(pieces[-1].end).is_same(ramp.to)
	assert_float(pieces[-1].join()[0].x).is_equal_approx(4.5 * TILE, TOLERANCE)


func _straight() -> HoleRamp:
	return HoleRamp.new(
		HoleRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.EAST),
		HoleRampEnd.new(4, Rect2i(5, 0, 1, 1), GridSide.WEST),
		0.0
	)


func _pieces(ramp: HoleRamp) -> Array[HoleRampPiece]:
	var shape := HoleRampShape.new(ramp, _grid)
	var pieces: Array[HoleRampPiece] = []
	for section: int in HoleRampShape.SEGMENTS:
		pieces.append(HoleRampPiece.new(ramp, shape, section, _grid.tile_size))
	return pieces
