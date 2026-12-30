extends GdUnitTestSuite
## ReachableTilesFinder: the ball goes on to tiles whose floor is level or lower along the
## shared edge, and on from those; a step up, a wall, a block or water stops it, and so does
## whoever asks. SCN-07.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")

var _tiles: Array[PlacedTile] = []


func before_test() -> void:
	_tiles = []


func test_it_goes_on_from_tile_to_tile() -> void:
	var row: Array[PlacedTile] = [_add(&"floor", 0), _add(&"floor", 1), _add(&"floor", 2)]

	assert_array(_find_from(row[0])).contains_exactly_in_any_order(row)


func test_a_tile_that_touches_only_at_a_corner_is_out_of_reach() -> void:
	var start: PlacedTile = _add(&"floor", 0)
	_add_at(&"floor", Vector2i(1, 1))

	assert_array(_find_from(start)).contains_exactly([start])


func test_it_goes_up_a_ramp_to_the_deck_at_its_top() -> void:
	var start: PlacedTile = _add(&"floor", 0)
	var ramp: PlacedTile = _add(&"ramp_2", 1)
	var deck: PlacedTile = _add(&"floor", 2, 2)

	assert_array(_find_from(start)).contains_exactly_in_any_order([start, ramp, deck])


func test_it_goes_down_a_ramp() -> void:
	var low: PlacedTile = _add(&"floor", 0)
	var ramp: PlacedTile = _add(&"ramp_2", 1)
	var deck: PlacedTile = _add(&"floor", 2, 2)

	assert_array(_find_from(deck)).contains_exactly_in_any_order([low, ramp, deck])


func test_it_goes_up_a_ramp_two_cells_long() -> void:
	var start: PlacedTile = _add(&"floor", 0)
	var ramp: PlacedTile = _add(&"ramp_long", 1)
	var deck: PlacedTile = _add(&"floor", 3, 1)

	assert_array(_find_from(start)).contains_exactly_in_any_order([start, ramp, deck])


func test_it_does_not_get_on_a_ramp_from_its_side() -> void:
	var start: PlacedTile = _add(&"floor", 0)
	# Turned once it climbs to the south, so its side faces the start.
	_add(&"ramp_2", 1, 0, 1)

	assert_array(_find_from(start)).contains_exactly([start])


func test_it_does_not_climb_a_step() -> void:
	var start: PlacedTile = _add(&"floor", 0)
	_add(&"floor", 1, 1)

	assert_array(_find_from(start)).contains_exactly([start])


func test_it_drops_to_a_lower_floor() -> void:
	var start: PlacedTile = _add(&"floor", 0, 3)
	var low: PlacedTile = _add(&"floor", 1, 0)

	assert_array(_find_from(start)).contains_exactly_in_any_order([start, low])


func test_it_lands_on_the_highest_of_the_floors_below() -> void:
	var start: PlacedTile = _add(&"floor", 0, 6)
	_add(&"floor", 1, 0)
	var landing: PlacedTile = _add(&"floor", 1, 3)
	_add(&"floor", 1, 1)
	_add(&"floor", 1, 9)

	assert_array(_find_from(start)).contains_exactly_in_any_order([start, landing])


func test_a_wall_on_its_own_tile_stops_it() -> void:
	var start: PlacedTile = _add(&"floor", 0, 0, 0, GridSide.EAST)
	_add(&"floor", 1)

	assert_array(_find_from(start)).contains_exactly([start])


func test_a_wall_on_the_tile_beside_stops_it() -> void:
	var start: PlacedTile = _add(&"floor", 0)
	_add(&"floor", 1, 0, 0, GridSide.WEST)

	assert_array(_find_from(start)).contains_exactly([start])


func test_a_block_along_the_whole_edge_stops_it() -> void:
	# The bank closes its east and its south.
	var start: PlacedTile = _add(&"bank_corner", 0)
	_add(&"floor", 1)

	assert_array(_find_from(start)).contains_exactly([start])


func test_a_block_of_the_tile_beside_stops_it() -> void:
	var start: PlacedTile = _add(&"floor", 2)
	# Turned twice, the bank closes its west and its north.
	_add(&"bank_corner", 3, 0, 2)

	assert_array(_find_from(start)).contains_exactly([start])


func test_it_drops_over_the_wall_of_a_lower_tile() -> void:
	var start: PlacedTile = _add(&"floor", 0, 1)
	var low: PlacedTile = _add(&"floor", 1, 0, 0, GridSide.WEST)

	assert_array(_find_from(start)).contains_exactly_in_any_order([start, low])


func test_it_drops_over_the_block_of_a_lower_tile() -> void:
	var start: PlacedTile = _add(&"floor", 0, 1)
	var low: PlacedTile = _add(&"bank_corner", 1, 0, 2)

	assert_array(_find_from(start)).contains_exactly_in_any_order([start, low])


func test_it_goes_through_the_opening_between_two_blocks() -> void:
	var start: PlacedTile = _add(&"floor", 0)
	var hall: PlacedTile = _add(&"narrow_hall", 1)
	var end: PlacedTile = _add(&"floor", 2)

	assert_array(_find_from(start)).contains_exactly_in_any_order([start, hall, end])


func test_it_does_not_go_on_to_water() -> void:
	var start: PlacedTile = _add(&"floor", 0)
	_add(&"water", 1)
	_add(&"floor", 2)

	assert_array(_find_from(start)).contains_exactly([start])


func test_it_does_not_go_through_a_tile_it_may_not_enter() -> void:
	var start: PlacedTile = _add(&"floor", 0)
	var closed: PlacedTile = _add(&"floor", 1)
	_add(&"floor", 2)

	var found: Array[PlacedTile] = _finder().find_from(
		start, func(tile: PlacedTile) -> bool: return tile != closed
	)

	assert_array(found).contains_exactly([start])


func test_it_goes_round_what_it_may_not_enter() -> void:
	var start: PlacedTile = _add(&"floor", 0)
	var closed: PlacedTile = _add(&"floor", 1)
	var end: PlacedTile = _add(&"floor", 2)
	var way_round: Array[PlacedTile] = []
	for column: int in 3:
		way_round.append(_add_at(&"floor", Vector2i(column, 1)))

	var found: Array[PlacedTile] = _finder().find_from(
		start, func(tile: PlacedTile) -> bool: return tile != closed
	)

	assert_array(found).contains_exactly_in_any_order([start, end] + way_round)


## Every tile the ball reaches from [param start], wherever it is.
func _find_from(start: PlacedTile) -> Array[PlacedTile]:
	return _finder().find_from(start, func(_tile: PlacedTile) -> bool: return true)


func _finder() -> ReachableTilesFinder:
	return ReachableTilesFinder.new(_tiles, LIBRARY.grid)


## Puts a tile in the row the specs go along, from west to east.
func _add(
	id: StringName, column: int, layer: int = 0, turns: int = 0, walls: int = 0
) -> PlacedTile:
	return _add_at(id, Vector2i(column, 0), layer, turns, walls)


func _add_at(
	id: StringName, cell: Vector2i, layer: int = 0, turns: int = 0, walls: int = 0
) -> PlacedTile:
	var placed := HoleTile.new(id, turns, walls)
	var tile := PlacedTile.new(LIBRARY.find(id), placed, cell, layer, LIBRARY.grid)
	_tiles.append(tile)
	return tile
