extends GdUnitTestSuite
## KeptPartsFinder: what the ball can go on to stays whole as far as it shows in the circle,
## ground and walls; what hides the ball is cut, and what the ball cannot reach is left to the
## cutout. SCN-07.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TILE: float = 0.25
const STEP: float = 0.0625
const BALL_RADIUS: float = 0.021
const RADIUS: float = 0.35
## From the south, 45 degrees down: a tile hides what lies to its north.
const VIEW_RAY := Vector3(0.0, -1.0, -1.0)

var _hole: HoleData
var _build: HoleBuild


func before_test() -> void:
	_hole = HoleData.new()
	for layer: int in 6:
		_hole.add_layer(1)
	_place(&"floor", Vector2i.ZERO)


func test_the_floor_under_the_ball_stays() -> void:
	var parts: Array[int] = _find_kept(Vector2.ZERO)

	assert_array(parts).contains([_ground_at(Vector2i.ZERO)])


func test_a_ramp_in_front_of_the_ball_stays_with_its_walls() -> void:
	_place(&"ramp_2", Vector2i(0, 1), 0, 1, GridSide.EAST | GridSide.WEST)

	var parts: Array[int] = _find_kept(Vector2.ZERO)

	assert_array(parts).contains([_ground_at(Vector2i(0, 1)), _walls_at(Vector2i(0, 1))])


func test_a_flexible_ramp_in_front_of_the_ball_stays_with_its_walls() -> void:
	_place(&"floor", Vector2i(0, 4), 2)
	var low := HoleRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.SOUTH)
	var high := HoleRampEnd.new(2, Rect2i(0, 4, 1, 1), GridSide.NORTH)
	_hole.ramps.append(HoleRamp.new(low, high))

	var parts: Array[int] = _find_kept(Vector2.ZERO)

	assert_array(parts).contains([_build.ramps[0].ground_part, _build.ramps[0].walls_part])


func test_a_flexible_ramp_that_bends_round_in_front_of_the_ball_is_cut_only_there() -> void:
	# Out to the east and back along the row to the south, four steps up.
	_place(&"floor", Vector2i(0, 1), 4)
	var low := HoleRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.EAST)
	var high := HoleRampEnd.new(4, Rect2i(0, 1, 1, 1), GridSide.EAST)
	_hole.ramps.append(HoleRamp.new(low, high, 0.9))

	# On the ramp itself, just out of the tile.
	var parts: Array[int] = _find_kept(Vector2(0.15, 0.0), VIEW_RAY, 2.0)

	assert_array(parts).contains([_build.ramps[0].ground_part])
	assert_array(parts).not_contains([_build.ramps[-1].ground_part])


func test_a_block_the_ball_cannot_climb_is_cut() -> void:
	# Beside the ball, it hides nothing of it.
	_place(&"floor", Vector2i(1, 0), 4)

	var parts: Array[int] = _find_kept(Vector2.ZERO)

	assert_array(parts).not_contains([_ground_at(Vector2i(1, 0))])


func test_a_deck_the_ball_can_go_on_to_is_cut_where_it_hides_the_ball() -> void:
	# From the ball, up to the east and round to a deck in front of it.
	_place(&"ramp_2", Vector2i(1, 0))
	_place(&"floor", Vector2i(2, 0), 2)
	_place(&"floor", Vector2i(2, 1), 2)
	_place(&"floor", Vector2i(1, 1), 2)
	_place(&"floor", Vector2i(0, 1), 2)

	var parts: Array[int] = _find_kept(Vector2(0.08, 0.08))

	assert_array(parts).contains([_ground_at(Vector2i(1, 1))])
	assert_array(parts).not_contains([_ground_at(Vector2i(0, 1))])


func test_a_ramp_whose_higher_half_hides_the_ball_is_cut() -> void:
	# It climbs to the west in front of the ball, which gets on it from the east.
	_place(&"floor", Vector2i(1, 0))
	_place(&"floor", Vector2i(1, 1))
	_place(&"ramp_2", Vector2i(0, 1), 0, 2)

	var parts: Array[int] = _find_kept(Vector2(-0.09, 0.08))

	assert_array(parts).contains([_ground_at(Vector2i(1, 1))])
	assert_array(parts).not_contains([_ground_at(Vector2i(0, 1))])


func test_a_slab_the_camera_sees_the_ball_under_stays() -> void:
	_place(&"floor", Vector2i(0, 1))
	_place(&"ramp_2", Vector2i(1, 1))
	_place(&"ramp_2", Vector2i(2, 1), 2)
	_place(&"floor", Vector2i(3, 1), 4)
	for column: int in 4:
		_place(&"floor", Vector2i(column, 0), 4)
	# The way goes up and round to a slab over the ball, with nothing between them.
	_place(&"floor", Vector2i(0, 1), 4)
	_hole.set_ground(Vector2i(0, 1), false)

	var parts: Array[int] = _find_kept(Vector2(0.0, 0.3), VIEW_RAY, 2.0)

	assert_array(parts).contains([_tile_at(Vector2i(0, 1), 4).ground_part])


func test_a_sloped_slab_that_hides_the_ball_under_it_is_cut() -> void:
	for cell: Vector2i in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(-2, 0), Vector2i(-2, 1)]:
		_place(&"floor", cell)
	# The way goes round and up to a ramp over the ball, with nothing between them.
	_place(&"ramp_1", Vector2i(-1, 1))
	_place(&"ramp_2", Vector2i(0, 1), 1)
	_hole.set_ground(Vector2i(0, 1), false)

	# There the bottom of the slab is as high as the top of the ball.
	var parts: Array[int] = _find_kept(Vector2(-0.041, 0.37), VIEW_RAY, 2.0)

	assert_array(parts).contains([_ground_at(Vector2i(-1, 1))])
	assert_array(parts).not_contains([_tile_at(Vector2i(0, 1), 1).ground_part])


func test_the_floor_stays_while_the_ball_drops_into_the_cup() -> void:
	_place(&"cup", Vector2i.ZERO)

	var parts: Array[int] = _find_kept(Vector2.ZERO, VIEW_RAY, RADIUS, 0.03)

	assert_array(parts).contains([_ground_at(Vector2i.ZERO)])


func test_a_tile_out_of_the_circle_is_left_out() -> void:
	for column: int in range(1, 4):
		_place(&"floor", Vector2i(column, 0))

	var parts: Array[int] = _find_kept(Vector2.ZERO)

	assert_array(parts).contains([_ground_at(Vector2i(1, 0))])
	assert_array(parts).not_contains([_ground_at(Vector2i(3, 0))])


func test_walls_that_hide_the_ball_are_cut_without_their_tile() -> void:
	# The ball lies near the top of a ramp, behind the thick walls of the hall it leads to.
	_place(&"ramp_2", Vector2i(0, 1), 0, 1)
	_place(&"narrow_hall", Vector2i(0, 2), 2, 1)

	var parts: Array[int] = _find_kept(Vector2(0.09, 0.33))

	assert_array(parts).contains([_ground_at(Vector2i(0, 2))])
	assert_array(parts).not_contains([_walls_at(Vector2i(0, 2))])


func test_with_no_tile_under_the_ball_nothing_stays() -> void:
	assert_array(_find_kept(Vector2(TILE * 3.0, 0.0))).is_empty()


func test_from_a_camera_that_does_not_look_down_nothing_stays() -> void:
	assert_array(_find_kept(Vector2.ZERO, Vector3.FORWARD)).is_empty()


func _place(id: StringName, cell: Vector2i, layer: int = 0, turns: int = 0, walls: int = 0) -> void:
	_hole.set_tile(layer, cell, HoleTile.new(id, turns, walls))


## The parts that stay for a ball at [param place] on the ground, at rest on the floor there or
## [param sunk] metres lower.
func _find_kept(
	place: Vector2, view_ray: Vector3 = VIEW_RAY, radius: float = RADIUS, sunk: float = 0.0
) -> Array[int]:
	_build = auto_free(TileHoleBuilder.new(LIBRARY).bake(_hole))
	var under: PlacedTile = _tile_at(Vector2i((place / TILE).round()))
	var floor_height: float = 0.0 if under == null else under.floor_at(place)
	var ball := Vector3(place.x, floor_height + BALL_RADIUS - sunk, place.y)
	var across: Vector3 = Vector3.RIGHT * BALL_RADIUS
	var up: Vector3 = Vector3(0.0, 1.0, -1.0).normalized() * BALL_RADIUS
	var points: PackedVector3Array = [ball, ball + across, ball - across, ball + up, ball - up]
	var finder := KeptPartsFinder.new(_build, _hole, LIBRARY.grid)
	return finder.find(ball, points, ball.y + BALL_RADIUS, view_ray, radius)


func _ground_at(cell: Vector2i) -> int:
	return _tile_at(cell).ground_part


func _walls_at(cell: Vector2i) -> int:
	return _tile_at(cell).walls_part


## The lowest tile on [param cell] from [param layer] up.
func _tile_at(cell: Vector2i, layer: int = 0) -> PlacedTile:
	for tile: PlacedTile in _build.tiles:
		if tile.cells.has(cell) and tile.layer >= layer:
			return tile
	return null
