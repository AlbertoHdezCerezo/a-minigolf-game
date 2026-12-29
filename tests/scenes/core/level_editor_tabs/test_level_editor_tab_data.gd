extends GdUnitTestSuite
## LevelEditorTabData: the layer being edited stays the same one, wherever it goes, when
## layers are added, removed or moved and when that is undone; when it goes itself, the
## nearest takes its place. EDIT-05, EDIT-19.

const LAYERS: int = 5

var _tab: LevelEditorTabData


func before_test() -> void:
	var level := LevelData.new()
	while level.layers.size() < LAYERS:
		level.add_layer(0)
	# One tile in each, on a cell of its own: moving two layers that are the same is no change.
	for index: int in LAYERS:
		level.set_tile(index, Vector2i(index, 0), LevelTile.new(&"floor"))
	_tab = LevelEditorTabData.new(level)


func test_the_layer_edited_is_the_lowest_first_and_one_the_level_has() -> void:
	assert_int(_tab.active_layer).is_equal(0)

	_tab.active_layer = 99

	assert_int(_tab.active_layer).is_equal(LAYERS - 1)


func test_the_layer_edited_is_followed_when_one_is_added_under_it() -> void:
	_tab.active_layer = 2

	_run(LevelCommandLibrary.add_layer(0))
	assert_int(_tab.active_layer).is_equal(3)

	_tab.history.undo()
	assert_int(_tab.active_layer).is_equal(2)

	_tab.history.redo()
	assert_int(_tab.active_layer).is_equal(3)


func test_the_layer_edited_is_followed_when_another_is_removed(
	removed: int, expected: int, _test_parameters: Array = [[0, 1], [4, 2]]
) -> void:
	_tab.active_layer = 2

	_run(LevelCommandLibrary.remove_layer(removed))
	assert_int(_tab.active_layer).is_equal(expected)

	_tab.history.undo()
	assert_int(_tab.active_layer).is_equal(2)


func test_the_layer_edited_is_followed_when_it_or_another_is_moved(
	from: int, to: int, expected: int, _test_parameters: Array = [[2, 4, 4], [0, 3, 1], [4, 1, 3]]
) -> void:
	_tab.active_layer = 2

	_run(LevelCommandLibrary.move_layer(from, to))
	assert_int(_tab.active_layer).is_equal(expected)

	_tab.history.undo()
	assert_int(_tab.active_layer).is_equal(2)


func test_the_nearest_layer_takes_the_place_of_the_one_edited_when_it_goes(
	edited: int, expected: int, _test_parameters: Array = [[2, 2], [4, 3]]
) -> void:
	_tab.active_layer = edited

	_run(LevelCommandLibrary.remove_layer(edited))

	assert_int(_tab.active_layer).is_equal(expected)


func _run(command: LevelCommand) -> void:
	_tab.history.run(command)
	_tab.history.commit()
