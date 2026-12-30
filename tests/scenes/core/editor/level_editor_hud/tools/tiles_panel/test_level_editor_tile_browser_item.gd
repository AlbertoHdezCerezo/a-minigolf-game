extends GdUnitTestSuite
## LevelEditorTileBrowserItem: a tile as the tiles panel lists it, called by its name and
## kept by its category. EDIT-08, ARC-21.


func _tile(kind: CourseTile.Kind) -> CourseTile:
	var tile := CourseTile.new()
	tile.id = &"ramp_1"
	tile.display_name = "tile.ramp_1.name"
	tile.kind = kind
	return tile


## Its preview is a node no one puts in a tree here, so the test frees it.
func _item(tile: CourseTile) -> LevelEditorTileBrowserItem:
	var item := LevelEditorTileBrowserItem.new(tile)
	auto_free(item.preview)
	return item


func test_it_is_called_as_its_tile_and_its_picture_is_drawn_by_its_preview() -> void:
	var tile: CourseTile = _tile(CourseTile.Kind.RAMP)
	var item := _item(tile)

	assert_str(item.id).is_equal("ramp_1")
	assert_str(item.title).is_equal("Ramp, 1 step")
	assert_object(item.preview.tile).is_same(tile)
	assert_object(item.picture).is_same(item.preview.get_texture())


func test_it_is_noted_and_tagged_by_the_category_of_its_tile() -> void:
	var item := _item(_tile(CourseTile.Kind.OBSTACLE))

	assert_str(item.note).is_equal(LevelEditorTileBrowserItem.CATEGORY_NAMES[&"obstacle"])
	assert_array(item.tags).is_equal([&"obstacle"])


func test_every_kind_of_tile_has_a_category_with_a_name() -> void:
	for kind: CourseTile.Kind in CourseTile.Kind.values():
		var item := _item(_tile(kind))

		assert_int(item.tags.size()).is_equal(1)
		assert_str(item.note).is_not_empty()
