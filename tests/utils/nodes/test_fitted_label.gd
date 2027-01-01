extends GdUnitTestSuite
## FittedLabel: words with room are as its font has them; longer ones get closer together first,
## and then smaller, until they fit; and it fits itself again when its words change. PLAT-12.

const FONT: FontFile = preload("res://assets/fonts/josefin_sans/josefin_sans.ttf")
const ROOM: float = 120.0
const FULL: int = 20
const APART: int = 4

var _label: FittedLabel


func before_test() -> void:
	var font := FontVariation.new()
	font.base_font = FONT
	font.spacing_glyph = APART
	_label = auto_free(FittedLabel.new())
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.add_theme_font_override(&"font", font)
	_label.full_size = FULL
	_label.room = ROOM
	add_child(_label)


func test_words_with_room_are_at_their_full_size() -> void:
	_label.write("Play")

	assert_int(_size()).is_equal(FULL)
	assert_int(_apart()).is_equal(APART)


func test_longer_words_first_get_closer_together() -> void:
	_label.write("New journey")

	assert_int(_size()).is_equal(FULL)
	assert_int(_apart()).is_less(APART)
	assert_float(_width()).is_less_equal(ROOM)


func test_words_too_long_for_that_get_smaller_until_they_fit() -> void:
	_label.write("Another new journey")

	assert_int(_size()).is_less(FULL)
	assert_float(_width()).is_less_equal(ROOM)


func test_they_never_get_smaller_than_the_smallest() -> void:
	_label.smallest_size = 15
	_label.write("Another new journey, longer than any room there is for it")

	assert_int(_size()).is_equal(15)


func test_capitals_take_the_room_they_need() -> void:
	_label.uppercase = true
	_label.write("New journey")

	assert_float(_width()).is_less_equal(ROOM)


func test_only_the_longest_of_its_lines_counts() -> void:
	_label.write("Play\nPlay\nPlay\nPlay")

	assert_int(_size()).is_equal(FULL)


func test_short_words_after_long_ones_are_at_their_full_size_again() -> void:
	_label.write("Another new journey")
	_label.write("Play")

	assert_int(_size()).is_equal(FULL)
	assert_int(_apart()).is_equal(APART)


func _size() -> int:
	return _label.get_theme_font_size(&"font_size")


func _apart() -> int:
	return (_label.get_theme_font(&"font") as FontVariation).spacing_glyph


func _width() -> float:
	return _label.get_minimum_size().x
