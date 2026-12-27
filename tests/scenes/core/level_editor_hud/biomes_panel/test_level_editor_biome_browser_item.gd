extends GdUnitTestSuite
## LevelEditorBiomeBrowserItem: it is called by its biome's name, noted by its state, and
## knows when its picture is not of its biome as it is. EDIT-13, ARC-21.

var _item: LevelEditorBiomeBrowserItem
var _biome: BiomeConfig


func before_test() -> void:
	_item = LevelEditorBiomeBrowserItem.new(&"dusk")
	_biome = BiomeConfig.new().copy()
	_biome.resource_name = "Dusk"


func test_it_is_called_by_the_name_of_its_biome() -> void:
	_item.show_biome(_biome, true, false, false)

	assert_str(_item.id).is_equal("dusk")
	assert_str(_item.title).is_equal("Dusk")
	assert_bool(_item.can_be_copied).is_true()
	assert_bool(_item.can_be_deleted).is_true()


func test_a_biome_with_no_name_is_called_so() -> void:
	_biome.resource_name = ""

	_item.show_biome(_biome, false, false, false)

	assert_str(_item.title).is_equal(LevelEditorBiomeBrowserItem.NO_NAME)


func test_the_biome_of_the_level_is_noted_in_use() -> void:
	_item.show_biome(_biome, false, false, true)

	assert_str(_item.note).is_equal(LevelEditorBiomeBrowserItem.NOTE_IN_USE)
	assert_bool(_item.is_state_positive).is_true()
	assert_bool(_item.is_changed).is_false()


func test_a_biome_with_changes_is_noted_not_saved_with_how_many() -> void:
	_item.show_biome(_biome, false, true, true, 3)

	assert_str(_item.note).is_equal(LevelEditorBiomeBrowserItem.NOTE_NOT_SAVED)
	assert_str(_item.state).is_equal(LevelEditorBiomeBrowserItem.CHANGED_MANY % 3)
	assert_bool(_item.is_state_positive).is_false()
	assert_bool(_item.is_changed).is_true()


func test_it_needs_a_picture_until_it_is_given_one_and_again_when_its_biome_changes() -> void:
	_item.show_biome(_biome, false, false, false)
	assert_bool(_item.needs_picture()).is_true()

	_item.show_picture(null)
	assert_bool(_item.needs_picture()).is_false()

	_biome.fog.strength = 0.25
	assert_bool(_item.needs_picture()).is_true()


func test_a_picture_it_is_given_is_put_in_the_one_it_has() -> void:
	_item.show_biome(_biome, false, false, false)
	var picture: Texture2D = _item.picture

	_item.show_picture(Image.create_empty(8, 4, false, Image.FORMAT_RGBA8))

	assert_object(_item.picture).is_same(picture)
	assert_vector(_item.picture.get_size()).is_equal(Vector2(8.0, 4.0))
