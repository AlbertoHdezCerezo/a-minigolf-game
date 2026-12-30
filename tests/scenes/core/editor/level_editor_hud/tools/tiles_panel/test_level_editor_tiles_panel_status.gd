extends GdUnitTestSuite
## LevelEditorTilesPanelStatus: what the tiles panel shows, with how the picked tile is
## turned. Every change is announced. EDIT-08, TILE-07, ARC-21.

var _status: LevelEditorTilesPanelStatus
var _changes: Array[bool] = []


func before_test() -> void:
	_status = LevelEditorTilesPanelStatus.new()
	_changes = []
	_status.changed.connect(func() -> void: _changes.append(true))


func test_a_turn_of_the_picked_tile_is_kept_and_announced() -> void:
	_status.quarter_turns = 2

	assert_int(_status.quarter_turns).is_equal(2)
	assert_int(_changes.size()).is_equal(1)
