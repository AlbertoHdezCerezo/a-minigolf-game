extends GdUnitTestSuite
## LevelEditorLayerHintsFormat: the hints read back as they were written, one left out shows,
## and a text that is wrong is refused. EDIT-05.


func test_the_hints_read_back_as_they_were() -> void:
	var hints := LevelEditorLayerHints.new()
	hints.are_layers_numbered = false
	hints.is_placement_height_shown = false

	var format: TextFormat = LevelEditorLayerHints.store.format
	var read: LevelEditorLayerHints = format.parse(format.to_text(hints)).value

	assert_bool(read.is_active_layer_highlighted).is_true()
	assert_bool(read.are_layers_numbered).is_false()
	assert_bool(read.are_layers_below_set_apart).is_true()
	assert_bool(read.is_placement_height_shown).is_false()


func test_a_hint_left_out_shows() -> void:
	var read: LevelEditorLayerHints = (
		LevelEditorLayerHints.store.read('{"version": 1, "active_layer": false}').value
	)

	assert_bool(read.is_active_layer_highlighted).is_false()
	assert_bool(read.are_layers_numbered).is_true()
	assert_bool(read.are_layers_below_set_apart).is_true()
	assert_bool(read.is_placement_height_shown).is_true()


func test_a_wrong_text_is_refused(
	text: String,
	_test_parameters: Array = [
		['{"version": 2}'],
		['{"version": 1, "active_layer": 1}'],
		['{"version": 1, "sound": true}'],
	]
) -> void:
	assert_object(LevelEditorLayerHints.store.read(text).value).is_null()
