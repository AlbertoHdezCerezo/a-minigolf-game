extends GdUnitTestSuite
## LevelEditHistory: every change is made at once, a gesture is one step, and undo and redo
## step through them exactly. EDIT-03, EDIT-19.

var _level: LevelData
var _history: LevelEditHistory
var _changes: int


func before_test() -> void:
	_level = LevelData.new()
	_history = LevelEditHistory.new(_level)
	_changes = 0
	_history.changed.connect(func() -> void: _changes += 1)


func test_a_change_is_made_at_once_and_announced() -> void:
	_history.run(_place(1))

	assert_array(_placed()).is_equal([1])
	assert_int(_changes).is_equal(1)


func test_undo_and_redo_step_through_the_edits_in_order() -> void:
	_edit(1)
	_edit(2)

	_history.undo()
	assert_array(_placed()).is_equal([1])
	_history.undo()
	assert_array(_placed()).is_empty()
	_history.redo()
	_history.redo()
	assert_array(_placed()).is_equal([1, 2])


func test_undo_and_redo_with_nothing_to_do_leave_the_level_alone() -> void:
	_edit(1)
	_history.redo()
	assert_array(_placed()).is_equal([1])

	_history.undo()
	_history.undo()

	assert_array(_placed()).is_empty()
	assert_object(_history.command_to_undo()).is_null()
	assert_object(_history.command_to_redo()).is_not_null()


func test_the_changes_of_one_gesture_are_one_step() -> void:
	for x: int in [1, 2, 3]:
		_history.run(_place(x))
	_history.commit()

	_history.undo()

	assert_array(_placed()).is_empty()
	assert_object(_history.command_to_undo()).is_null()


func test_undo_in_the_middle_of_a_gesture_takes_the_gesture_back() -> void:
	_edit(1)
	_history.undo()
	_history.run(_place(2))

	assert_object(_history.command_to_undo()).is_not_null()
	_history.undo()

	assert_array(_placed()).is_empty()
	_history.redo()
	assert_array(_placed()).is_equal([2])


func test_redo_in_the_middle_of_a_gesture_has_nothing_to_do_again() -> void:
	_edit(1)
	_history.undo()
	_history.run(_place(2))

	assert_object(_history.command_to_redo()).is_null()
	_history.redo()

	assert_array(_placed()).is_equal([2])


func test_a_gesture_called_off_leaves_nothing_to_undo_or_do_again() -> void:
	_edit(1)
	_history.run(_place(2))

	_history.cancel()

	assert_array(_placed()).is_equal([1])
	assert_object(_history.command_to_redo()).is_null()
	_history.undo()
	assert_array(_placed()).is_empty()


func test_a_new_edit_drops_the_steps_that_were_taken_back() -> void:
	_edit(1)
	_edit(2)
	_history.undo()

	_edit(3)

	assert_object(_history.command_to_redo()).is_null()
	_history.undo()
	assert_array(_placed()).is_equal([1])


func test_a_gesture_that_changed_nothing_is_not_a_step() -> void:
	_history.run(_place(1))
	_history.run(LevelCommandLibrary.remove_tile(0, Vector2i(1, 0)))

	_history.commit()

	assert_object(_history.command_to_undo()).is_null()


func test_the_oldest_steps_are_forgotten_past_the_limit() -> void:
	for x: int in LevelEditHistory.LIMIT + 2:
		_edit(x)

	while _history.command_to_undo() != null:
		_history.undo()

	assert_array(_placed()).is_equal([0, 1])


func test_a_step_is_known_by_the_first_command_that_changed_something() -> void:
	_history.run(LevelCommandLibrary.remove_tile(0, Vector2i.ZERO))
	_history.run(LevelCommandLibrary.add_layer(1))
	_history.run(_place(1))
	assert_str(_history.command_to_undo().name).is_equal("add_layer")
	_history.commit()
	_edit(2)
	assert_str(_history.command_to_undo().name).is_equal("place_tile")

	_history.undo()

	assert_str(_history.command_to_undo().name).is_equal("add_layer")
	assert_str(_history.command_to_redo().name).is_equal("place_tile")


func test_each_step_is_announced_and_an_empty_one_is_not() -> void:
	_edit(1)
	assert_int(_changes).is_equal(2)
	_history.commit()
	assert_int(_changes).is_equal(2)
	_history.undo()
	assert_int(_changes).is_equal(3)
	_history.redo()
	assert_int(_changes).is_equal(4)


## A step that places a floor tile on the cell `x` of the first row.
func _edit(x: int) -> void:
	_history.run(_place(x))
	_history.commit()


func _place(x: int) -> LevelCommand:
	return LevelCommandLibrary.place_tile(0, Vector2i(x, 0), LevelTile.new(&"floor"))


## The cells of the first row that hold a tile, in order.
func _placed() -> Array[int]:
	var cells: Array[int] = []
	for cell: Vector2i in _level.layers[0].tiles:
		cells.append(cell.x)
	cells.sort()
	return cells
