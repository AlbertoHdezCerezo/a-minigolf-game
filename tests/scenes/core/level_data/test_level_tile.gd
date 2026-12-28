extends GdUnitTestSuite
## LevelTile: two placed tiles can be compared.


func test_a_tile_turned_differently_is_not_equal() -> void:
	var tile := LevelTile.new(&"ramp_1", 3)

	assert_bool(tile.equals(LevelTile.new(&"ramp_1", 2))).is_false()


func test_a_tile_with_other_walls_is_not_equal() -> void:
	var tile := LevelTile.new(&"floor", 0, GridSide.NORTH)

	assert_bool(tile.equals(LevelTile.new(&"floor", 0, GridSide.SOUTH))).is_false()


func test_no_tile_is_not_equal() -> void:
	assert_bool(LevelTile.new(&"floor").equals(null)).is_false()
