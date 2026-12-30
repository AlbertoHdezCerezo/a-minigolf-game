extends GdUnitTestSuite
## ReachableTilesFinder, the tile under a place: the highest whose floor is below it. SCN-07.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TILE: float = 0.25


func test_the_tile_under_a_place_is_the_highest_one_below_it() -> void:
	var tiles: Array[PlacedTile] = [_floor_on(0), _floor_on(2), _floor_on(1), _floor_on(6)]
	var finder := ReachableTilesFinder.new(tiles, [], LIBRARY.grid)

	assert_object(finder.find_under(Vector3(TILE + 0.1, 0.2, 0.1))).is_same(tiles[1])


func test_no_tile_is_under_a_place_beside_the_hole() -> void:
	var finder := ReachableTilesFinder.new([_floor_on(0)], [], LIBRARY.grid)

	assert_object(finder.find_under(Vector3(0.0, 0.2, 0.0))).is_null()


## A floor on [param layer], one cell to the east of the middle.
func _floor_on(layer: int) -> PlacedTile:
	return PlacedTile.new(
		LIBRARY.find(&"floor"), HoleTile.new(&"floor"), Vector2i(1, 0), layer, LIBRARY.grid
	)
