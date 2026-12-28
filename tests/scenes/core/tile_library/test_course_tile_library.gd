extends GdUnitTestSuite
## CourseTileLibrary: tiles are found by id, and the library of the game registers the straight
## tiles, each with a name, edges that fit its shape and wall variants within those edges.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const STRAIGHT_TILES: Array[StringName] = [
	&"floor",
	&"tee",
	&"cup",
	&"ramp_1",
	&"ramp_2",
	&"ramp_long",
	&"bank_corner",
	&"gate",
	&"funnel",
	&"narrow_hall",
	&"bumper_post",
]


func test_a_tile_is_found_by_its_id() -> void:
	var library := CourseTileLibrary.new()
	var tile := CourseTile.new()
	tile.id = &"floor"
	library.tiles = [tile]

	assert_object(library.find(&"floor")).is_same(tile)


func test_an_unknown_id_finds_no_tile() -> void:
	var library := CourseTileLibrary.new()

	assert_object(library.find(&"moat")).is_null()


func test_a_tile_appended_after_a_search_is_found() -> void:
	var library := CourseTileLibrary.new()
	library.find(&"floor")
	var tile := CourseTile.new()
	tile.id = &"floor"
	library.tiles.append(tile)

	assert_object(library.find(&"floor")).is_same(tile)


func test_the_game_registers_every_straight_tile() -> void:
	for id: StringName in STRAIGHT_TILES:
		(
			assert_object(LIBRARY.find(id))
			. override_failure_message("%s is not registered" % id)
			. is_not_null()
		)


func test_no_id_is_registered_twice() -> void:
	var seen: Array[StringName] = []
	for tile: CourseTile in LIBRARY.tiles:
		assert_bool(seen.has(tile.id)).override_failure_message("%s twice" % tile.id).is_false()
		seen.append(tile.id)


func test_every_tile_has_an_id_a_size_and_edges_that_are_sides() -> void:
	for tile: CourseTile in LIBRARY.tiles:
		assert_str(String(tile.id)).is_not_empty()
		assert_bool(tile.size.x >= 1 and tile.size.y >= 1).is_true()
		assert_int(tile.wall_sides & ~GridSide.EVERY_SIDE).is_equal(0)


func test_every_tile_has_a_name_and_a_description() -> void:
	for tile: CourseTile in LIBRARY.tiles:
		assert_str(tile.display_name).is_not_empty()
		assert_str(tile.description).is_not_empty()


func test_wall_variants_only_wall_edges_that_can_carry_one() -> void:
	for tile: CourseTile in LIBRARY.tiles:
		assert_dict(tile.wall_variants).is_not_empty()
		for variant: String in tile.wall_variants:
			(
				assert_int(tile.wall_variants[variant] & ~tile.wall_sides)
				. override_failure_message("%s, %s" % [tile.id, variant])
				. is_equal(0)
			)


func test_a_ramp_climbs_and_is_walled_only_along_its_sides() -> void:
	for tile: CourseTile in LIBRARY.tiles:
		if tile.kind != CourseTile.Kind.RAMP:
			continue
		assert_int(tile.rise).override_failure_message(tile.id).is_greater(0)
		assert_int(tile.wall_sides).override_failure_message(tile.id).is_equal(
			GridSide.NORTH | GridSide.SOUTH
		)


func test_only_ramps_climb() -> void:
	for tile: CourseTile in LIBRARY.tiles:
		if tile.kind != CourseTile.Kind.RAMP:
			assert_int(tile.rise).override_failure_message(tile.id).is_equal(0)


func test_one_tile_is_the_tee_and_one_the_cup() -> void:
	var tees: Array[StringName] = []
	var cups: Array[StringName] = []
	for tile: CourseTile in LIBRARY.tiles:
		if tile.marker == CourseTile.Marker.TEE:
			tees.append(tile.id)
		elif tile.marker == CourseTile.Marker.CUP:
			cups.append(tile.id)

	assert_array(tees).contains_exactly([&"tee"])
	assert_array(cups).contains_exactly([&"cup"])


func test_the_walls_of_a_tile_stay_inside_its_cells() -> void:
	var half: float = LIBRARY.grid.tile_size * 0.5
	for tile: CourseTile in LIBRARY.tiles:
		var reach := Rect2(-half, -half, tile.size.x * half * 2.0, tile.size.y * half * 2.0)
		for block: PackedVector2Array in tile.blocks:
			for point: Vector2 in block:
				(
					assert_bool(reach.grow(0.0001).has_point(point))
					. override_failure_message("%s: %s" % [tile.id, point])
					. is_true()
				)


func test_the_height_step_is_a_quarter_of_a_tile() -> void:
	assert_float(LIBRARY.grid.height_step * 4.0).is_equal_approx(LIBRARY.grid.tile_size, 0.0001)


func test_the_water_tile_is_one_cell_that_carries_no_wall() -> void:
	var water: CourseTile = LIBRARY.find(&"water")

	assert_int(water.kind).is_equal(CourseTile.Kind.WATER)
	assert_vector(water.size).is_equal(Vector2i.ONE)
	assert_int(water.wall_sides).is_equal(0)
