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
