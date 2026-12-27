extends GdUnitTestSuite
## LevelEditorTileBrowserItem: a tile as the tiles panel lists it, called by its name and
## kept by its category. EDIT-08, ARC-21.

const STAR: Texture2D = preload("res://lib/ui/components/icons/star.svg")


func _tile(kind: CourseTile.Kind) -> CourseTile:
	var tile := CourseTile.new()
	tile.id = &"ramp_1"
	tile.display_name = "Ramp, 1 step"
	tile.kind = kind
	return tile


func test_it_is_called_as_its_tile_and_has_the_picture_it_is_given() -> void:
	var item := LevelEditorTileBrowserItem.new(_tile(CourseTile.Kind.RAMP), STAR)

	assert_str(item.id).is_equal("ramp_1")
	assert_str(item.title).is_equal("Ramp, 1 step")
	assert_object(item.picture).is_same(STAR)


func test_it_is_noted_and_tagged_by_the_category_of_its_tile() -> void:
	var item := LevelEditorTileBrowserItem.new(_tile(CourseTile.Kind.OBSTACLE), STAR)

	assert_str(item.note).is_equal("Obstacles")
	assert_array(item.tags).is_equal([&"obstacle"])


func test_every_kind_of_tile_has_a_category_with_a_name() -> void:
	for kind: CourseTile.Kind in CourseTile.Kind.values():
		var item := LevelEditorTileBrowserItem.new(_tile(kind), STAR)

		assert_int(item.tags.size()).is_equal(1)
		assert_str(item.note).is_not_empty()
