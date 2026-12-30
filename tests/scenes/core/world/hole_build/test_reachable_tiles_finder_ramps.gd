extends GdUnitTestSuite
## ReachableTilesFinder and flexible ramps: the ball goes from the tiles at one end along every
## stretch to those at the other, walls or not, and is found on the stretch it is over. TILE-14,
## SCN-07.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TILE: float = 0.25
const STEP: float = 0.0625

var _hole: HoleData
var _build: HoleBuild
var _finder: ReachableTilesFinder


func before_test() -> void:
	_hole = HoleData.new()
	_hole.add_layer(1)
	_hole.add_layer(2)
	_hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	_hole.set_tile(2, Vector2i(4, 0), HoleTile.new(&"floor", 0, GridSide.EVERY_SIDE))


func test_it_goes_up_and_down_a_ramp_between_walled_tiles(
	side: int,
	width: int,
	_test_parameters := [
		[GridSide.NORTH, 1],
		[GridSide.EAST, 1],
		[GridSide.SOUTH, 1],
		[GridSide.WEST, 1],
		[GridSide.EAST, 2],
		[GridSide.SOUTH, 2],
	]
) -> void:
	_hole = HoleData.new()
	_hole.add_layer(1)
	var out: Vector2i = GridSide.offset(side)
	var along := Vector2i(absi(out.y), absi(out.x))
	for step: int in width:
		_hole.set_tile(0, along * step, HoleTile.new(&"floor", 0, GridSide.EVERY_SIDE))
		_hole.set_tile(1, along * step + out * 4, HoleTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	var size: Vector2i = Vector2i.ONE + along * (width - 1)
	var low := HoleRampEnd.new(0, Rect2i(Vector2i.ZERO, size), side)
	var high := HoleRampEnd.new(1, Rect2i(out * 4, size), GridSide.opposite(side))
	_hole.ramps.append(HoleRamp.new(low, high, 0.5, 0.0, width))
	_bake()

	# Walled all round, the tiles beside each other are joined by the ramp alone.
	var everything: Array[HolePiece] = []
	everything.assign(_build.tiles)
	everything.append_array(_build.ramps)
	for start: PlacedTile in _build.tiles:
		assert_array(_find_from(start)).contains_exactly_in_any_order(everything)


func test_a_ramp_is_reached_only_from_the_tiles_it_meets() -> void:
	# Three walled tiles along the side: the ramp is one tile wide, at the middle one.
	for row: int in [-1, 1]:
		_hole.set_tile(0, Vector2i(0, row), HoleTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	_join(Rect2i(0, -1, 1, 3))

	for tile: PlacedTile in _build.tiles:
		var is_met: bool = tile.cell.y == 0
		assert_bool(_find_from(tile).has(_build.ramps[0])).is_equal(is_met)


func test_the_ball_drops_on_to_a_ramp_lower_than_the_tile_and_does_not_climb_back() -> void:
	# The ramp leaves the high side of a climbing tile at the height of its low one.
	_hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"ramp_1"))
	_join(Rect2i(0, 0, 1, 1))

	assert_bool(_find_from(_build.tiles[0]).has(_build.ramps[0])).is_true()
	assert_bool(_find_from(_build.ramps[0]).has(_build.tiles[0])).is_false()


func test_the_stretch_under_a_ball_on_a_ramp_is_found() -> void:
	_join(Rect2i(0, 0, 1, 1))
	for piece: HoleRampPiece in _build.ramps:
		var shape: HoleRampShape = piece.shape
		var middle: Vector3 = shape.centres[piece.section].lerp(
			shape.centres[piece.section + 1], 0.5
		)
		assert_object(_finder.find_under(middle + Vector3.UP * 0.02)).is_same(piece)
		assert_object(_finder.find_under(middle + Vector3.BACK * TILE)).is_null()


## Joins [param tiles] on the lowest layer to the deck two steps up, four tiles to the east.
func _join(tiles: Rect2i) -> void:
	_hole.ramps.append(
		HoleRamp.new(
			HoleRampEnd.new(0, tiles, GridSide.EAST),
			HoleRampEnd.new(2, Rect2i(4, 0, 1, 1), GridSide.WEST)
		)
	)
	_bake()


func _bake() -> void:
	_build = auto_free(TileHoleBuilder.new(LIBRARY).bake(_hole))
	_finder = ReachableTilesFinder.new(_build.tiles, _build.ramps, LIBRARY.grid)


func _find_from(start: HolePiece) -> Array[HolePiece]:
	return _finder.find_from(start, func(_piece: HolePiece) -> bool: return true)
