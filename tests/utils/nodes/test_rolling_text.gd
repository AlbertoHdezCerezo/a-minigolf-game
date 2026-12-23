extends GdUnitTestSuite
## RollingText: a text of one RollingTextCell per character. Only the characters that change
## slide, and they keep their place counted from the right when the text grows or shrinks.

const TOLERANCE: float = 0.0001

var _text: RollingText


func before_test() -> void:
	_text = auto_free(RollingText.new())
	add_child(_text)


func test_a_text_gets_one_cell_for_each_character() -> void:
	_text.show_text("0:07", false)

	assert_str(_text.text).is_equal("0:07")
	assert_array(_shown()).is_equal(["0", ":", "0", "7"])


func test_only_the_characters_that_change_slide() -> void:
	_text.show_text("0:07", false)

	_text.show_text("0:08")

	assert_array(_shown()).is_equal(["0", ":", "0", "8"])
	assert_array(_leaving()).is_equal(["", "", "", "7"])


func test_a_longer_text_grows_on_the_left() -> void:
	_text.show_text("9", false)

	_text.show_text("10")

	assert_array(_shown()).is_equal(["1", "0"])
	assert_array(_leaving()).is_equal(["", "9"])


func test_a_shorter_text_drops_its_cells_on_the_left() -> void:
	_text.show_text("12", false)

	_text.show_text("0")
	await get_tree().process_frame

	assert_array(_shown()).is_equal(["0"])
	assert_array(_leaving()).is_equal(["2"])


func test_the_cells_take_the_slide_time_of_the_text() -> void:
	_text.slide_time = 0.25

	_text.show_text("7", false)

	assert_float(_cell(0).slide_time).is_equal_approx(0.25, TOLERANCE)


func test_a_text_keeps_the_room_of_its_longest_text() -> void:
	var reserved: RollingText = auto_free(RollingText.new())
	reserved.longest_text = "00"
	add_child(reserved)
	reserved.show_text("9", false)
	var width_of_one: float = reserved.get_combined_minimum_size().x

	reserved.show_text("10", false)

	assert_float(width_of_one).is_greater(0.0)
	assert_float(reserved.get_combined_minimum_size().x).is_equal_approx(width_of_one, TOLERANCE)


func _cell(index: int) -> RollingTextCell:
	return _text.get_child(index)


## The text of each cell, from left to right.
func _shown() -> Array[String]:
	var texts: Array[String] = []
	for index: int in _text.get_child_count():
		texts.append(_cell(index).text)
	return texts


## The text sliding out of each cell, from left to right.
func _leaving() -> Array[String]:
	var texts: Array[String] = []
	for index: int in _text.get_child_count():
		var label: Label = _cell(index).get_node("%Leaving")
		texts.append(label.text)
	return texts
