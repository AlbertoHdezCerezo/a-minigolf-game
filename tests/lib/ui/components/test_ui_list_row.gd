extends GdUnitTestSuite
## UiListRow: a row of a list. A press on it says pressed; a press on a button inside it
## is the button's. One that can be put in order says when the finger leaves it above or
## below, once a frame, and such a drag is not a press. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const ROW: PackedScene = preload("res://lib/ui/components/ui_list_row.tscn")
const BUTTON: PackedScene = preload("res://lib/ui/components/ui_icon_button.tscn")
const AT: Vector2 = Vector2(40.0, 200.0)
const SIZE: Vector2 = Vector2(240.0, 32.0)

var _stage: UiStage
var _row: UiListRow
var _presses: Array[bool] = []
var _moves: Array[int] = []
var _ends: Array[bool] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_presses = []
	_moves = []
	_ends = []
	_row = ROW.instantiate()
	_row.title = "Layer 2"
	_row.note = "24 tiles"
	_stage.add(_row, AT)
	_row.size = SIZE
	_row.pressed.connect(func() -> void: _presses.append(true))
	_row.moved.connect(func(by: int) -> void: _moves.append(by))
	_row.drag_ended.connect(func(is_kept: bool) -> void: _ends.append(is_kept))
	await get_tree().process_frame
	_row.size = SIZE


func test_it_shows_its_name_and_its_note() -> void:
	assert_str((_row.get_node("%Title") as Label).text).is_equal("Layer 2")
	assert_str((_row.get_node("%Note") as Label).text).is_equal("24 tiles")


func test_with_no_note_it_shows_none() -> void:
	_row.note = ""

	assert_bool((_row.get_node("%Note") as Label).visible).is_false()


func test_a_press_on_it_says_pressed() -> void:
	_stage.tap(_row)

	assert_int(_presses.size()).is_equal(1)


func test_picked_it_is_filled() -> void:
	_row.is_picked = true

	assert_bool(_row.is_filled()).is_true()


func test_a_press_on_a_button_inside_it_is_the_buttons() -> void:
	var button: UiIconButton = BUTTON.instantiate()
	var button_presses: Array[bool] = []
	button.pressed.connect(func() -> void: button_presses.append(true))
	_row.get_trailing().add_child(button)
	await get_tree().process_frame

	_stage.tap(button)

	assert_int(button_presses.size()).is_equal(1)
	assert_array(_presses).is_empty()


func test_a_drag_does_not_move_a_row_that_stays_in_place() -> void:
	_stage.screen.press(0, _stage.centre_of(_row))
	_stage.screen.drag(0, _stage.centre_of(_row) + Vector2(0.0, SIZE.y * 2.0))
	_stage.screen.release(0)

	assert_array(_moves).is_empty()
	assert_int(_presses.size()).is_equal(0)


func test_a_finger_below_it_says_it_moved_down() -> void:
	_row.is_draggable = true
	_stage.screen.press(0, _stage.centre_of(_row))

	_stage.screen.drag(0, _stage.centre_of(_row) + Vector2(0.0, SIZE.y))

	assert_array(_moves).is_equal([1])


func test_a_finger_above_it_says_it_moved_up() -> void:
	_row.is_draggable = true
	_stage.screen.press(0, _stage.centre_of(_row))

	_stage.screen.drag(0, _stage.centre_of(_row) - Vector2(0.0, SIZE.y))

	assert_array(_moves).is_equal([-1])


func test_a_finger_still_on_it_moves_nothing() -> void:
	_row.is_draggable = true
	_stage.screen.press(0, _stage.centre_of(_row))

	_stage.screen.drag(0, _stage.centre_of(_row) + Vector2(0.0, SIZE.y * 0.4))

	assert_array(_moves).is_empty()


func test_it_says_it_moved_once_a_frame() -> void:
	_row.is_draggable = true
	var start: Vector2 = _stage.centre_of(_row)
	_stage.screen.press(0, start)
	_stage.screen.drag(0, start + Vector2(0.0, SIZE.y))

	_stage.screen.drag(0, start + Vector2(0.0, SIZE.y * 2.0))
	assert_array(_moves).is_equal([1])
	await get_tree().process_frame
	_stage.screen.drag(0, start + Vector2(0.0, SIZE.y * 2.0 + 1.0))

	assert_array(_moves).is_equal([1, 1])


func test_a_drag_that_moved_it_is_not_a_press() -> void:
	_row.is_draggable = true
	var start: Vector2 = _stage.centre_of(_row)
	_stage.screen.press(0, start)
	_stage.screen.drag(0, start + Vector2(0.0, SIZE.y))
	_stage.screen.drag(0, start)

	_stage.screen.release(0)

	assert_array(_presses).is_empty()
	assert_array(_ends).is_equal([true])


func test_a_drag_called_off_says_it_is_not_kept() -> void:
	_row.is_draggable = true
	var start: Vector2 = _stage.centre_of(_row)
	_stage.screen.press(0, start)
	_stage.screen.drag(0, start + Vector2(0.0, SIZE.y))

	_stage.screen.cancel(0)

	assert_array(_ends).is_equal([false])


func test_told_to_fit_its_name_it_is_as_wide_as_the_name_needs() -> void:
	_row.title = "A name far too long for a row to hold"
	var cut: float = _row.get_combined_minimum_size().x

	_row.fits_title = true

	assert_float(_row.get_combined_minimum_size().x).is_greater(cut)
