extends GdUnitTestSuite
## UiGridList: a grid of cells to pick one from. It owns which one is picked. It fits the
## columns its width allows, or the number it is given, and a hidden cell takes no place.
## A cell picked from code says nothing. ARC-21.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const THUMBNAIL: PackedScene = preload("res://lib/ui/components/ui_thumbnail.tscn")
const AT: Vector2 = Vector2(20.0, 100.0)
const CELL: float = 60.0
const GAP: int = 10

var _stage: UiStage
var _grid: UiGridList
var _cells: Array[UiThumbnail] = []
var _picks: Array[int] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_picks = []
	_cells = []
	_grid = UiGridList.new()
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.gap = GAP
	for index: int in 5:
		var cell: UiThumbnail = THUMBNAIL.instantiate()
		_grid.add_child(cell)
		_cells.append(cell)
	_stage.add(_grid, AT)
	# Room for three cells and their gaps, and not for a fourth.
	_grid.size = Vector2(3.0 * CELL + 2.0 * GAP + 5.0, 200.0)
	_grid.picked.connect(func(index: int) -> void: _picks.append(index))
	await get_tree().process_frame


func test_it_fits_the_columns_its_width_allows() -> void:
	assert_int(_grid.get_column_count()).is_equal(3)
	assert_object(_cells[2].position).is_equal(Vector2(2.0 * (CELL + GAP), 0.0))
	assert_object(_cells[3].position).is_equal(Vector2(0.0, CELL + GAP))


func test_it_has_the_columns_it_is_given() -> void:
	_grid.columns = 2
	await get_tree().process_frame

	assert_object(_cells[2].position).is_equal(Vector2(0.0, CELL + GAP))


func test_its_cells_are_the_size_it_says() -> void:
	assert_object(_cells[0].size).is_equal(Vector2(CELL, CELL))


func test_it_is_as_tall_as_its_rows() -> void:
	assert_float(_grid.get_combined_minimum_size().y).is_equal(2.0 * CELL + GAP)


func test_a_press_on_a_cell_picks_it() -> void:
	_stage.tap(_cells[3])

	assert_array(_picks).is_equal([3])
	assert_bool(_cells[3].is_on).is_true()


func test_only_one_cell_is_picked() -> void:
	_stage.tap(_cells[3])

	_stage.tap(_cells[1])

	assert_bool(_cells[3].is_on).is_false()
	assert_bool(_cells[1].is_on).is_true()


func test_a_press_on_the_picked_cell_picks_nothing_and_says_it_was_pressed_again() -> void:
	var again: Array[int] = []
	_grid.pressed_again.connect(func(index: int) -> void: again.append(index))
	_stage.tap(_cells[3])
	assert_array(again).is_empty()

	_stage.tap(_cells[3])

	assert_array(_picks).is_equal([3])
	assert_array(again).is_equal([3])
	assert_bool(_cells[3].is_on).is_true()


func test_a_cell_picked_from_code_says_nothing() -> void:
	_grid.picked_index = 4

	assert_array(_picks).is_empty()
	assert_bool(_cells[4].is_on).is_true()


func test_a_hidden_cell_takes_no_place() -> void:
	_cells[0].visible = false
	await get_tree().process_frame

	assert_object(_cells[1].position).is_equal(Vector2.ZERO)


func test_a_hidden_cell_keeps_its_number() -> void:
	_cells[0].visible = false
	await get_tree().process_frame

	_stage.tap(_cells[1])

	assert_array(_picks).is_equal([1])


func test_a_cell_added_later_is_picked_too() -> void:
	var cell: UiThumbnail = THUMBNAIL.instantiate()
	_grid.add_child(cell)
	await get_tree().process_frame

	_stage.tap(cell)

	assert_array(_picks).is_equal([5])


func _hide_every_cell() -> void:
	for cell: UiThumbnail in _cells:
		cell.visible = false
	await get_tree().process_frame


func _blank_slate() -> UiBlankSlate:
	return _grid.get_child(-1, true) as UiBlankSlate


func test_with_no_cell_showing_it_shows_its_note() -> void:
	_grid.empty_note = "No tiles match"
	assert_bool(_blank_slate().visible).is_false()

	await _hide_every_cell()

	assert_bool(_blank_slate().visible).is_true()
	assert_str(_blank_slate().note).is_equal("No tiles match")


func test_with_nothing_to_say_it_shows_nothing_in_place_of_its_cells() -> void:
	await _hide_every_cell()

	assert_bool(_blank_slate().visible).is_false()


func test_a_press_on_the_button_it_shows_with_no_cell_is_said() -> void:
	var presses: Array[bool] = []
	_grid.empty_action_pressed.connect(func() -> void: presses.append(true))
	_grid.empty_action = "Show all"
	await _hide_every_cell()
	await get_tree().process_frame

	_stage.tap(_blank_slate().get_node("%Action") as Control)

	assert_int(presses.size()).is_equal(1)


func test_a_blank_slate_is_not_one_of_its_cells() -> void:
	_grid.empty_note = "No tiles match"

	assert_int(_grid.get_cells().size()).is_equal(5)
