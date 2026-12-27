extends GdUnitTestSuite
## LevelEditorTilesPanelStatus: what the tiles panel shows, every change of which is
## announced. EDIT-08, ARC-21.

var _status: LevelEditorTilesPanelStatus
var _changes: Array[bool] = []


func before_test() -> void:
	_status = LevelEditorTilesPanelStatus.new()
	_changes = []
	_status.changed.connect(func() -> void: _changes.append(true))


func test_it_starts_with_nothing_picked_starred_searched_or_filtered() -> void:
	assert_str(_status.picked_tile_id).is_empty()
	assert_array(_status.starred_tile_ids).is_empty()
	assert_str(_status.fuzzy_search_input).is_empty()
	assert_int(_status.filtered_tile_category).is_equal(LevelEditorTilesPanelStatus.EVERY_CATEGORY)


func test_a_tile_picked_is_announced() -> void:
	_status.picked_tile_id = &"ramp"

	assert_int(_changes.size()).is_equal(1)


func test_words_searched_for_are_announced() -> void:
	_status.fuzzy_search_input = "ramp"

	assert_int(_changes.size()).is_equal(1)


func test_a_category_is_announced() -> void:
	_status.filtered_tile_category = CourseTile.Kind.RAMP

	assert_int(_changes.size()).is_equal(1)


func test_a_tile_starred_is_kept_and_announced() -> void:
	_status.set_starred(&"ramp", true)

	assert_array(_status.starred_tile_ids).is_equal([&"ramp"])
	assert_int(_changes.size()).is_equal(1)


func test_a_star_taken_away_is_announced() -> void:
	_status.set_starred(&"ramp", true)

	_status.set_starred(&"ramp", false)

	assert_array(_status.starred_tile_ids).is_empty()
	assert_int(_changes.size()).is_equal(2)


func test_a_tile_starred_twice_is_kept_once_and_announced_once() -> void:
	_status.set_starred(&"ramp", true)

	_status.set_starred(&"ramp", true)

	assert_array(_status.starred_tile_ids).is_equal([&"ramp"])
	assert_int(_changes.size()).is_equal(1)
