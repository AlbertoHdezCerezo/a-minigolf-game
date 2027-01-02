extends GdUnitTestSuite
## LevelEditorFreeSides: the sides of tiles a flexible ramp can join are those with a level
## edge all along, nothing on it, and no tile of the layer or ramp across it. EDIT-09, TILE-14.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const ONE: Rect2i = Rect2i(0, 0, 1, 1)

var _hole: HoleData


func before_test() -> void:
	_hole = HoleData.new()
	_hole.add_layer(1)


func test_every_side_of_a_tile_alone_is_free_walls_or_not() -> void:
	_place(Vector2i.ZERO, HoleTile.new(&"floor", 0, GridSide.NORTH))

	assert_int(_sides_of(ONE)).is_equal(GridSide.EVERY_SIDE)


func test_a_side_with_a_tile_of_the_layer_across_it_is_not_free() -> void:
	_place(Vector2i.ZERO)
	_place(Vector2i(1, 0))
	_hole.set_tile(1, Vector2i(0, 1), HoleTile.new(&"floor"))

	assert_int(_sides_of(ONE)).is_equal(GridSide.EVERY_SIDE & ~GridSide.EAST)


func test_a_side_is_free_when_it_is_all_along() -> void:
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)]:
		_place(cell)

	# No tile on one cell of the west side, and one across half of the east side.
	assert_int(_sides_of(Rect2i(0, 0, 2, 2))).is_equal(GridSide.NORTH)


func test_only_the_low_side_of_a_climbing_tile_is_level_with_its_layer() -> void:
	# It climbs to the south.
	_place(Vector2i.ZERO, HoleTile.new(&"ramp_1", 1))

	assert_int(_sides_of(ONE)).is_equal(GridSide.NORTH)


func test_water_has_no_free_side() -> void:
	_place(Vector2i.ZERO, HoleTile.new(&"water"))

	assert_int(_sides_of(ONE)).is_equal(0)


func test_an_edge_a_tile_closes_with_its_own_block_is_not_free() -> void:
	# A tile of its own, with a block all along its east edge.
	var closed := CourseTile.new()
	closed.id = &"closed"
	closed.blocks = [
		PackedVector2Array(
			[
				Vector2(0.1, -0.125),
				Vector2(0.125, -0.125),
				Vector2(0.125, 0.125),
				Vector2(0.1, 0.125)
			]
		)
	]
	var library := CourseTileLibrary.new()
	library.grid = CourseGridData.new()
	library.tiles = [closed]
	_place(Vector2i.ZERO, HoleTile.new(&"closed", 1))

	var sides: int = LevelEditorFreeSides.new(_hole, 0, library).of(ONE)

	assert_int(sides).is_equal(GridSide.EVERY_SIDE & ~GridSide.SOUTH)


func test_a_side_a_ramp_joins_is_not_free() -> void:
	_place(Vector2i.ZERO)
	var low := HoleRampEnd.new(0, ONE, GridSide.EAST)
	_hole.add_ramp(HoleRamp.new(low, HoleRampEnd.new(1, Rect2i(3, 0, 1, 1), GridSide.WEST)))

	assert_int(_sides_of(ONE)).is_equal(GridSide.EVERY_SIDE & ~GridSide.EAST)


func test_tiles_longer_than_a_ramp_can_join_have_no_free_side() -> void:
	for x: int in HoleRampFormat.MAX_SIDE + 1:
		_place(Vector2i(x, 0))

	assert_int(_sides_of(Rect2i(0, 0, HoleRampFormat.MAX_SIDE, 1))).is_not_equal(0)
	assert_int(_sides_of(Rect2i(0, 0, HoleRampFormat.MAX_SIDE + 1, 1))).is_equal(0)


func test_the_tiles_within_an_area_are_found_by_all_the_cells_they_cover() -> void:
	_place(Vector2i(2, 2), HoleTile.new(&"ramp_long"))
	var sides := LevelEditorFreeSides.new(_hole, 0, LIBRARY)

	assert_that(sides.tiles_within(Rect2i(0, 0, 6, 6))).is_equal(Rect2i(2, 2, 2, 1))
	assert_bool(sides.tiles_within(Rect2i(0, 0, 2, 2)).has_area()).is_false()


func _place(cell: Vector2i, tile: HoleTile = HoleTile.new(&"floor")) -> void:
	_hole.set_tile(0, cell, tile)


func _sides_of(tiles: Rect2i) -> int:
	return LevelEditorFreeSides.new(_hole, 0, LIBRARY).of(tiles)
