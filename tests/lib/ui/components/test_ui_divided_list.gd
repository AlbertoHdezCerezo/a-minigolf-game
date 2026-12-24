extends GdUnitTestSuite
## UiDividedList: one line in the middle of the gap between each two rows that show, as wide
## as the list. ARC-21.

const ROW: Vector2 = Vector2(120.0, 20.0)
const GAP: int = 10

var _list: UiDividedList


func before_test() -> void:
	_list = auto_free(UiDividedList.new())
	_list.add_theme_constant_override(&"separation", GAP)
	for _row: int in 3:
		var row := Control.new()
		row.custom_minimum_size = ROW
		_list.add_child(row)
	add_child(_list)
	# The container places its rows on the next frame.
	await get_tree().process_frame


func test_there_is_a_line_between_each_two_rows() -> void:
	assert_int(_list.get_divider_rects().size()).is_equal(2)


func test_a_line_is_in_the_middle_of_the_gap_and_as_wide_as_the_list() -> void:
	var line: Rect2 = _list.get_divider_rects()[0]

	assert_float(line.get_center().y).is_equal(ROW.y + GAP / 2.0)
	assert_float(line.size.x).is_equal(_list.size.x)
	assert_float(line.size.y).is_equal(_list.divider_width)


func test_a_hidden_row_gets_no_line() -> void:
	(_list.get_child(1) as Control).hide()
	await get_tree().process_frame

	assert_int(_list.get_divider_rects().size()).is_equal(1)


func test_a_single_row_has_no_line() -> void:
	(_list.get_child(1) as Control).hide()
	(_list.get_child(2) as Control).hide()
	await get_tree().process_frame

	assert_array(_list.get_divider_rects()).is_empty()
