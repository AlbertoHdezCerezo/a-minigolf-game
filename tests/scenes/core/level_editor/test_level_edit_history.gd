extends GdUnitTestSuite
## LevelEditHistory: undo steps back through the edits and redo forward, a new edit drops the
## ones taken back, old edits fall off the far end, and it knows whether the level is as saved.

var _level: LevelData
var _history: LevelEditHistory
var _changes: int


func before_test() -> void:
	_level = LevelData.new()
	_history = LevelEditHistory.new()
	_changes = 0
	_history.changed.connect(func() -> void: _changes += 1)


func test_undo_and_redo_step_through_the_edits_in_order() -> void:
	_place(1)
	_place(2)

	assert_str(_history.undo().label).is_equal("Place 2")
	assert_array(_placed()).is_equal([1])
	assert_str(_history.undo().label).is_equal("Place 1")
	assert_array(_placed()).is_empty()
	assert_object(_history.undo()).is_null()
	assert_str(_history.redo().label).is_equal("Place 1")
	assert_str(_history.redo().label).is_equal("Place 2")
	assert_array(_placed()).is_equal([1, 2])
	assert_object(_history.redo()).is_null()


func test_the_labels_say_what_undo_and_redo_would_do() -> void:
	assert_str(_history.undo_label()).is_empty()
	_place(1)
	_place(2)
	_history.undo()

	assert_str(_history.undo_label()).is_equal("Place 1")
	assert_str(_history.redo_label()).is_equal("Place 2")
	assert_bool(_history.can_undo()).is_true()
	assert_bool(_history.can_redo()).is_true()


func test_a_new_edit_drops_the_edits_that_were_taken_back() -> void:
	_place(1)
	_place(2)
	_history.undo()

	_place(3)

	assert_bool(_history.can_redo()).is_false()
	assert_array(_placed()).is_equal([1, 3])
	_history.undo()
	_history.undo()
	assert_array(_placed()).is_empty()


func test_an_edit_that_changed_nothing_is_not_kept() -> void:
	_history.push(LevelEdit.new(_level, "Nothing"))
	_history.push(null)

	assert_bool(_history.can_undo()).is_false()
	assert_int(_changes).is_equal(0)


func test_the_oldest_edits_fall_off_past_the_limit() -> void:
	for x: int in LevelEditHistory.LIMIT + 5:
		_place(x)

	var undone: int = 0
	while _history.undo() != null:
		undone += 1

	assert_int(undone).is_equal(LevelEditHistory.LIMIT)
	assert_array(_placed()).is_equal([0, 1, 2, 3, 4])


func test_the_level_is_saved_until_it_changes_and_again_when_the_change_is_undone() -> void:
	assert_bool(_history.is_saved()).is_true()
	_place(1)
	assert_bool(_history.is_saved()).is_false()

	_history.mark_saved()
	_place(2)

	assert_bool(_history.is_saved()).is_false()
	_history.undo()
	assert_bool(_history.is_saved()).is_true()
	_history.undo()
	assert_bool(_history.is_saved()).is_false()


func test_a_saved_place_that_was_dropped_can_not_be_reached_again() -> void:
	_place(1)
	_history.mark_saved()
	_history.undo()

	_place(2)
	_history.undo()

	assert_bool(_history.is_saved()).is_false()


func test_clearing_forgets_every_edit_and_starts_as_saved() -> void:
	_place(1)

	_history.clear()

	assert_bool(_history.can_undo()).is_false()
	assert_bool(_history.is_saved()).is_true()
	assert_array(_placed()).is_equal([1])


func test_a_level_saved_before_the_oldest_edit_kept_is_never_saved_again() -> void:
	_history.mark_saved()
	for x: int in LevelEditHistory.LIMIT + 1:
		_place(x)

	while _history.can_undo():
		_history.undo()

	assert_bool(_history.is_saved()).is_false()


func test_every_step_is_announced() -> void:
	_place(1)
	_history.undo()
	_history.redo()
	_history.mark_saved()
	_history.clear()

	assert_int(_changes).is_equal(5)


## An edit that places a floor tile on the cell `x` of the first row.
func _place(x: int) -> void:
	var edit := LevelEdit.new(_level, "Place %d" % x)
	edit.set_tile(0, Vector2i(x, 0), LevelTile.new(&"floor"))
	_history.push(edit)


## The cells of the first row that hold a tile, in order.
func _placed() -> Array[int]:
	var cells: Array[int] = []
	for cell: Vector2i in _level.layers[0].tiles:
		cells.append(cell.x)
	cells.sort()
	return cells
