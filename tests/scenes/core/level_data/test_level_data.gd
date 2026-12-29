extends GdUnitTestSuite
## LevelData: tiles are placed on and cleared from the cells of a layer, and ground is solid
## under every cell unless it is left out.


func test_a_new_level_has_one_empty_layer() -> void:
	var level := LevelData.new()

	assert_int(level.layers.size()).is_equal(1)
	assert_dict(level.layers[0].tiles).is_empty()


func test_a_placed_tile_is_found_on_its_cell() -> void:
	var level := LevelData.new()
	var tile := LevelTile.new(&"floor")

	level.set_tile(0, Vector2i(2, -1), tile)

	assert_object(level.tile_at(0, Vector2i(2, -1))).is_same(tile)


func test_placing_no_tile_clears_the_cell() -> void:
	var level := LevelData.new()
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"floor"))

	level.set_tile(0, Vector2i.ZERO, null)

	assert_object(level.tile_at(0, Vector2i.ZERO)).is_null()


func test_a_layer_the_level_does_not_have_holds_no_tile() -> void:
	var level := LevelData.new()

	assert_object(level.tile_at(4, Vector2i.ZERO)).is_null()
	assert_object(level.tile_at(-1, Vector2i.ZERO)).is_null()


func test_placing_on_a_layer_the_level_does_not_have_is_an_error() -> void:
	var level := LevelData.new()

	await (
		assert_error(func() -> void: level.set_tile(2, Vector2i.ZERO, LevelTile.new(&"floor")))
		. is_push_error("LevelData: there is no layer 2.")
	)


func test_ground_is_solid_until_left_out() -> void:
	var level := LevelData.new()

	assert_bool(level.has_ground(Vector2i(1, 1))).is_true()
	level.set_ground(Vector2i(1, 1), false)
	assert_bool(level.has_ground(Vector2i(1, 1))).is_false()


func test_ground_can_be_put_back() -> void:
	var level := LevelData.new()
	level.set_ground(Vector2i(1, 1), false)

	level.set_ground(Vector2i(1, 1), true)

	assert_bool(level.has_ground(Vector2i(1, 1))).is_true()


func test_walls_are_set_on_a_tile_and_not_on_an_empty_cell() -> void:
	var level := LevelData.new()
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"ramp_1", 2, GridSide.WEST))

	level.set_walls(0, Vector2i.ZERO, GridSide.NORTH)
	level.set_walls(0, Vector2i.ONE, GridSide.NORTH)

	var walled := LevelTile.new(&"ramp_1", 2, GridSide.NORTH)
	assert_bool(level.tile_at(0, Vector2i.ZERO).equals(walled)).is_true()
	assert_object(level.tile_at(0, Vector2i.ONE)).is_null()


func test_a_moved_level_takes_the_tiles_of_every_layer_and_the_open_ground() -> void:
	var level: LevelData = _level_with_a_tee()
	level.add_layer(1)
	level.set_tile(1, Vector2i(1, 0), LevelTile.new(&"cup"))
	level.set_ground(Vector2i.ZERO, false)

	level.move(Vector2i(1, -2))

	assert_array(level.layers[0].tiles.keys()).is_equal([Vector2i(1, -2)])
	assert_array(level.layers[1].tiles.keys()).is_equal([Vector2i(2, -2)])
	assert_array(level.open_ground.keys()).is_equal([Vector2i(1, -2)])


func test_a_layer_added_at_the_bottom_lifts_the_others() -> void:
	var level: LevelData = _level_with_a_tee()

	level.add_layer(0)

	assert_int(level.layers.size()).is_equal(2)
	assert_object(level.tile_at(0, Vector2i.ZERO)).is_null()
	assert_object(level.tile_at(1, Vector2i.ZERO)).is_not_null()


func test_a_full_level_takes_no_more_layers() -> void:
	var level := LevelData.new()

	for index: int in LevelFormat.MAX_LAYERS + 1:
		level.add_layer(0)

	assert_int(level.layers.size()).is_equal(LevelFormat.MAX_LAYERS)


func test_a_full_level_takes_no_more_tiles_but_changes_those_it_has() -> void:
	var level := LevelData.new()
	level.add_layer(1)
	for index: int in LevelFormat.MAX_TILES:
		level.set_tile(0, Vector2i(index % 100, index / 100), LevelTile.new(&"floor"))

	level.set_tile(1, Vector2i.ZERO, LevelTile.new(&"floor"))
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))

	assert_object(level.tile_at(1, Vector2i.ZERO)).is_null()
	assert_str(level.tile_at(0, Vector2i.ZERO).tile).is_equal("tee")


func test_a_layer_is_removed_with_its_tiles_and_the_last_one_stays() -> void:
	var level: LevelData = _level_with_a_tee()
	level.add_layer(1)

	level.remove_layer(0)
	assert_object(level.tile_at(0, Vector2i.ZERO)).is_null()
	level.remove_layer(0)

	assert_int(level.layers.size()).is_equal(1)


func test_a_moved_layer_takes_its_tiles_with_it() -> void:
	var level: LevelData = _level_with_a_tee()
	level.add_layer(1)
	level.add_layer(2)

	level.move_layer(0, 2)

	assert_int(level.layers.size()).is_equal(3)
	assert_object(level.tile_at(2, Vector2i.ZERO)).is_not_null()


func test_a_layer_the_level_does_not_have_is_neither_removed_nor_moved() -> void:
	var level: LevelData = _level_with_a_tee()
	level.add_layer(1)

	level.remove_layer(2)
	level.move_layer(0, 2)
	level.move_layer(-1, 0)

	assert_int(level.layers.size()).is_equal(2)
	assert_object(level.tile_at(0, Vector2i.ZERO)).is_not_null()


func test_a_copy_says_the_same_and_changes_on_its_own() -> void:
	var level: LevelData = _level_with_a_tee()
	level.name = "First"
	level.biome = &"rose_terrace"
	level.ground_depth = 4
	level.set_ground(Vector2i.ONE, false)

	var copy: LevelData = level.copy()

	assert_bool(copy.equals(level)).is_true()
	copy.set_tile(0, Vector2i.ZERO, null)
	copy.set_ground(Vector2i.ONE, true)
	copy.add_layer(1)
	assert_object(level.tile_at(0, Vector2i.ZERO)).is_not_null()
	assert_bool(level.has_ground(Vector2i.ONE)).is_false()
	assert_int(level.layers.size()).is_equal(1)


func test_a_level_differs_by_any_thing_it_says(
	change: Callable,
	_test_parameters := [
		[func(level: LevelData) -> void: level.name = "Second"],
		[func(level: LevelData) -> void: level.biome = &"moon_harbour"],
		[func(level: LevelData) -> void: level.ground_depth = 4],
		[func(level: LevelData) -> void: level.set_ground(Vector2i.ZERO, false)],
		[func(level: LevelData) -> void: level.add_layer(1)],
		[func(level: LevelData) -> void: level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"cup"))],
		[func(level: LevelData) -> void: level.set_tile(0, Vector2i.ONE, LevelTile.new(&"tee"))],
		[func(level: LevelData) -> void: level.set_tile(0, Vector2i.ZERO, null)],
	]
) -> void:
	var level: LevelData = _level_with_a_tee()
	var other: LevelData = level.copy()

	change.call(other)

	assert_bool(level.equals(other)).is_false()


func _level_with_a_tee() -> LevelData:
	var level := LevelData.new()
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))
	return level
