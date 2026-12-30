extends GdUnitTestSuite
## PlacedTile: the cells a turned tile covers, the walls it carries, the height of its floor
## anywhere on it, and its points as places in the world. ARC-05, LVL-04.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TILE: float = 0.25
const STEP: float = 0.0625
const TOLERANCE: float = 0.0001


func test_a_long_tile_covers_its_cells_the_way_it_is_turned() -> void:
	var tile: PlacedTile = _place(&"ramp_long", Vector2i(2, 3), 0, 1)

	assert_array(tile.cells).contains_exactly_in_any_order([Vector2i(2, 3), Vector2i(2, 4)])


func test_it_carries_only_the_walls_its_tile_can() -> void:
	var tile: PlacedTile = _place(&"ramp_1", Vector2i.ZERO, 0, 0, GridSide.NORTH | GridSide.EAST)

	assert_int(tile.walled).is_equal(GridSide.NORTH)


func test_a_floor_is_as_high_as_its_layer() -> void:
	var tile: PlacedTile = _place(&"floor", Vector2i(1, 0), 3)

	assert_float(tile.floor_at(Vector2(TILE, 0.1))).is_equal_approx(STEP * 3.0, TOLERANCE)


func test_a_turned_ramp_climbs_the_way_it_faces() -> void:
	# One turn clockwise: it climbs to the south.
	var tile: PlacedTile = _place(&"ramp_2", Vector2i(1, 0), 1, 1)

	assert_float(tile.floor_at(Vector2(TILE, -0.125))).is_equal_approx(STEP, TOLERANCE)
	assert_float(tile.floor_at(Vector2(TILE, 0.125))).is_equal_approx(STEP * 3.0, TOLERANCE)


func test_a_point_of_a_turned_tile_is_a_place_in_the_world() -> void:
	var tile: PlacedTile = _place(&"floor", Vector2i(1, 0), 2, 1)

	var place: Vector3 = tile.in_space(Vector2(0.1, 0.0))

	assert_vector(place).is_equal_approx(Vector3(TILE, STEP * 2.0, 0.1), Vector3.ONE * TOLERANCE)


func test_a_place_in_the_world_is_a_point_of_a_turned_tile() -> void:
	var tile: PlacedTile = _place(&"floor", Vector2i(1, 0), 2, 1)

	var points: PackedVector2Array = tile.in_tile(PackedVector2Array([Vector2(TILE, 0.1)]))

	assert_vector(points[0]).is_equal_approx(Vector2(0.1, 0.0), Vector2.ONE * TOLERANCE)


func _place(
	id: StringName, cell: Vector2i, layer: int, turns: int = 0, walls: int = 0
) -> PlacedTile:
	return PlacedTile.new(
		LIBRARY.find(id), HoleTile.new(id, turns, walls), cell, layer, LIBRARY.grid
	)
