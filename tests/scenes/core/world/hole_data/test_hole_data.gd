extends GdUnitTestSuite
## HoleData: tiles are placed on and cleared from the cells of a layer, and ground is solid
## under every cell unless it is left out.


func test_a_new_hole_has_one_empty_layer() -> void:
	var hole := HoleData.new()

	assert_int(hole.layers.size()).is_equal(1)
	assert_dict(hole.layers[0].tiles).is_empty()


func test_a_placed_tile_is_found_on_its_cell() -> void:
	var hole := HoleData.new()
	var tile := HoleTile.new(&"floor")

	hole.set_tile(0, Vector2i(2, -1), tile)

	assert_object(hole.tile_at(0, Vector2i(2, -1))).is_same(tile)


func test_placing_no_tile_clears_the_cell() -> void:
	var hole := HoleData.new()
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"floor"))

	hole.set_tile(0, Vector2i.ZERO, null)

	assert_object(hole.tile_at(0, Vector2i.ZERO)).is_null()


func test_a_layer_the_hole_does_not_have_holds_no_tile() -> void:
	var hole := HoleData.new()

	assert_object(hole.tile_at(4, Vector2i.ZERO)).is_null()
	assert_object(hole.tile_at(-1, Vector2i.ZERO)).is_null()


func test_placing_on_a_layer_the_hole_does_not_have_is_an_error() -> void:
	var hole := HoleData.new()

	await (
		assert_error(func() -> void: hole.set_tile(2, Vector2i.ZERO, HoleTile.new(&"floor")))
		. is_push_error("HoleData: there is no layer 2.")
	)


func test_ground_is_solid_until_left_out() -> void:
	var hole := HoleData.new()

	assert_bool(hole.has_ground(Vector2i(1, 1))).is_true()
	hole.set_ground(Vector2i(1, 1), false)
	assert_bool(hole.has_ground(Vector2i(1, 1))).is_false()


func test_ground_can_be_put_back() -> void:
	var hole := HoleData.new()
	hole.set_ground(Vector2i(1, 1), false)

	hole.set_ground(Vector2i(1, 1), true)

	assert_bool(hole.has_ground(Vector2i(1, 1))).is_true()


func test_walls_are_set_on_a_tile_and_not_on_an_empty_cell() -> void:
	var hole := HoleData.new()
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"ramp_1", 2, GridSide.WEST))

	hole.set_walls(0, Vector2i.ZERO, GridSide.NORTH)
	hole.set_walls(0, Vector2i.ONE, GridSide.NORTH)

	var walled := HoleTile.new(&"ramp_1", 2, GridSide.NORTH)
	assert_bool(hole.tile_at(0, Vector2i.ZERO).equals(walled)).is_true()
	assert_object(hole.tile_at(0, Vector2i.ONE)).is_null()


func test_a_moved_hole_takes_the_tiles_of_every_layer_and_the_open_ground() -> void:
	var hole: HoleData = _hole_with_a_tee()
	hole.add_layer(1)
	hole.set_tile(1, Vector2i(1, 0), HoleTile.new(&"cup"))
	hole.set_ground(Vector2i.ZERO, false)

	hole.move(Vector2i(1, -2))

	assert_array(hole.layers[0].tiles.keys()).is_equal([Vector2i(1, -2)])
	assert_array(hole.layers[1].tiles.keys()).is_equal([Vector2i(2, -2)])
	assert_array(hole.open_ground.keys()).is_equal([Vector2i(1, -2)])


func test_a_layer_added_at_the_bottom_lifts_the_others() -> void:
	var hole: HoleData = _hole_with_a_tee()

	hole.add_layer(0)

	assert_int(hole.layers.size()).is_equal(2)
	assert_object(hole.tile_at(0, Vector2i.ZERO)).is_null()
	assert_object(hole.tile_at(1, Vector2i.ZERO)).is_not_null()


func test_a_full_hole_takes_no_more_layers() -> void:
	var hole := HoleData.new()

	for index: int in HoleFormat.MAX_LAYERS + 1:
		hole.add_layer(0)

	assert_int(hole.layers.size()).is_equal(HoleFormat.MAX_LAYERS)


func test_a_full_hole_takes_no_more_tiles_but_changes_those_it_has() -> void:
	var hole := HoleData.new()
	hole.add_layer(1)
	for index: int in HoleFormat.MAX_TILES:
		hole.set_tile(0, Vector2i(index % 100, index / 100), HoleTile.new(&"floor"))

	hole.set_tile(1, Vector2i.ZERO, HoleTile.new(&"floor"))
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"tee"))

	assert_object(hole.tile_at(1, Vector2i.ZERO)).is_null()
	assert_str(hole.tile_at(0, Vector2i.ZERO).tile).is_equal("tee")


func test_a_layer_is_removed_with_its_tiles_and_the_last_one_stays() -> void:
	var hole: HoleData = _hole_with_a_tee()
	hole.add_layer(1)

	hole.remove_layer(0)
	assert_object(hole.tile_at(0, Vector2i.ZERO)).is_null()
	hole.remove_layer(0)

	assert_int(hole.layers.size()).is_equal(1)


func test_a_moved_layer_takes_its_tiles_with_it() -> void:
	var hole: HoleData = _hole_with_a_tee()
	hole.add_layer(1)
	hole.add_layer(2)

	hole.move_layer(0, 2)

	assert_int(hole.layers.size()).is_equal(3)
	assert_object(hole.tile_at(2, Vector2i.ZERO)).is_not_null()


func test_a_layer_the_hole_does_not_have_is_neither_removed_nor_moved() -> void:
	var hole: HoleData = _hole_with_a_tee()
	hole.add_layer(1)

	hole.remove_layer(2)
	hole.move_layer(0, 2)
	hole.move_layer(-1, 0)

	assert_int(hole.layers.size()).is_equal(2)
	assert_object(hole.tile_at(0, Vector2i.ZERO)).is_not_null()


func test_a_copy_says_the_same_and_changes_on_its_own() -> void:
	var hole: HoleData = _hole_with_a_tee()
	hole.name = "First"
	hole.biome = &"rose_terrace"
	hole.ground_depth = 4
	hole.set_ground(Vector2i.ONE, false)

	var copy: HoleData = hole.copy()

	assert_bool(copy.equals(hole)).is_true()
	copy.set_tile(0, Vector2i.ZERO, null)
	copy.set_ground(Vector2i.ONE, true)
	copy.add_layer(1)
	assert_object(hole.tile_at(0, Vector2i.ZERO)).is_not_null()
	assert_bool(hole.has_ground(Vector2i.ONE)).is_false()
	assert_int(hole.layers.size()).is_equal(1)


func test_a_hole_differs_by_any_thing_it_says(
	change: Callable,
	_test_parameters := [
		[func(hole: HoleData) -> void: hole.name = "Second"],
		[func(hole: HoleData) -> void: hole.biome = &"moon_harbour"],
		[func(hole: HoleData) -> void: hole.ground_depth = 4],
		[func(hole: HoleData) -> void: hole.set_ground(Vector2i.ZERO, false)],
		[func(hole: HoleData) -> void: hole.add_layer(1)],
		[func(hole: HoleData) -> void: hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"cup"))],
		[func(hole: HoleData) -> void: hole.set_tile(0, Vector2i.ONE, HoleTile.new(&"tee"))],
		[func(hole: HoleData) -> void: hole.set_tile(0, Vector2i.ZERO, null)],
	]
) -> void:
	var hole: HoleData = _hole_with_a_tee()
	var other: HoleData = hole.copy()

	change.call(other)

	assert_bool(hole.equals(other)).is_false()


func test_the_fingerprint_changes_with_the_tiles_and_the_ground_but_not_with_the_look() -> void:
	var hole: HoleData = _hole_with_a_tee()
	var renamed: HoleData = hole.copy()
	renamed.name = "Second"
	renamed.biome = &"moon_harbour"
	var walled: HoleData = hole.copy()
	walled.set_walls(0, Vector2i.ZERO, GridSide.NORTH)
	var open: HoleData = hole.copy()
	open.set_ground(Vector2i.ZERO, false)

	assert_str(renamed.fingerprint()).is_equal(hole.fingerprint())
	assert_str(walled.fingerprint()).is_not_equal(hole.fingerprint())
	assert_str(open.fingerprint()).is_not_equal(hole.fingerprint())


func _hole_with_a_tee() -> HoleData:
	var hole := HoleData.new()
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"tee"))
	return hole
