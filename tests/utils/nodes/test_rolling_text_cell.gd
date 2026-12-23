extends GdUnitTestSuite
## RollingTextCell: a short text that changes by sliding. A change shown at once is in place with
## nothing left of the old text; a sliding change starts with the old text leaving and the
## new one still hidden. Every digit takes the same width, so a counter does not shake.

const ROLLING_TEXT_CELL: PackedScene = preload("res://utils/nodes/rolling_text_cell.tscn")
const TOLERANCE: float = 0.0001

var _cell: RollingTextCell
var _current: Label
var _leaving: Label


func before_test() -> void:
	_cell = auto_free(ROLLING_TEXT_CELL.instantiate())
	add_child(_cell)
	_current = _cell.get_node("%Current")
	_leaving = _cell.get_node("%Leaving")


func test_a_text_shown_at_once_is_in_place() -> void:
	_cell.show_text("5", false)

	assert_str(_cell.text).is_equal("5")
	assert_str(_current.text).is_equal("5")
	assert_float(_current.modulate.a).is_equal_approx(1.0, TOLERANCE)
	assert_float(_current.position.y).is_equal_approx(0.0, TOLERANCE)
	assert_float(_leaving.modulate.a).is_equal_approx(0.0, TOLERANCE)


func test_a_sliding_change_starts_with_the_old_text_leaving() -> void:
	_cell.show_text("1", false)

	_cell.show_text("2")

	assert_str(_cell.text).is_equal("2")
	assert_str(_leaving.text).is_equal("1")
	assert_float(_leaving.modulate.a).is_equal_approx(1.0, TOLERANCE)
	assert_str(_current.text).is_equal("2")
	assert_float(_current.modulate.a).is_equal_approx(0.0, TOLERANCE)
	assert_float(_current.position.y).is_greater(0.0)


func test_the_same_text_again_slides_nothing() -> void:
	_cell.show_text("1", false)

	_cell.show_text("1")

	assert_str(_leaving.text).is_empty()
	assert_float(_current.modulate.a).is_equal_approx(1.0, TOLERANCE)


func test_a_change_with_no_slide_time_is_in_place_at_once() -> void:
	_cell.slide_time = 0.0
	_cell.show_text("1", false)

	_cell.show_text("2")

	assert_str(_leaving.text).is_empty()
	assert_float(_current.modulate.a).is_equal_approx(1.0, TOLERANCE)


func test_every_digit_takes_the_same_width() -> void:
	_cell.show_text("1", false)
	var narrow: float = _cell.custom_minimum_size.x

	_cell.show_text("8", false)

	assert_float(narrow).is_greater(0.0)
	assert_float(_cell.custom_minimum_size.x).is_equal_approx(narrow, TOLERANCE)


func test_another_character_takes_its_own_width() -> void:
	_cell.show_text("0", false)
	var digit_width: float = _cell.custom_minimum_size.x

	_cell.show_text(":", false)

	assert_float(_cell.custom_minimum_size.x).is_less(digit_width)
