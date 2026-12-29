extends GdUnitTestSuite
## LevelLayer: a copy has the same tiles, is known as the same layer and changes on its own.


func test_a_copy_has_the_same_tiles_and_changes_on_its_own() -> void:
	var layer: LevelLayer = _layer_with(LevelTile.new(&"tee"))

	var copy: LevelLayer = layer.copy()

	assert_bool(copy.equals(layer)).is_true()
	assert_object(copy.identity).is_same(layer.identity)
	assert_object(LevelLayer.new().identity).is_not_same(layer.identity)
	copy.tiles.clear()
	assert_int(layer.tiles.size()).is_equal(1)


func test_layers_are_equal_by_what_their_tiles_say() -> void:
	var layer: LevelLayer = _layer_with(LevelTile.new(&"tee"))

	assert_bool(layer.equals(_layer_with(LevelTile.new(&"tee")))).is_true()
	assert_bool(layer.equals(_layer_with(LevelTile.new(&"tee", 1)))).is_false()
	assert_bool(layer.equals(LevelLayer.new())).is_false()


func _layer_with(tile: LevelTile) -> LevelLayer:
	var layer := LevelLayer.new()
	layer.tiles[Vector2i.ZERO] = tile
	return layer
