extends GdUnitTestSuite
## UiNameRow: a name as wide as its words with what follows right after it, a name cut
## short that asks for no room, and the room left given to what expands. ARC-21.

const WIDTH: float = 200.0
const PENCIL: Vector2 = Vector2(20.0, 20.0)

var _row: UiNameRow
var _name: Label
var _pencil: Control


func before_test() -> void:
	_row = auto_free(UiNameRow.new())
	_name = Label.new()
	_name.text = "Wall"
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_pencil = Control.new()
	_pencil.custom_minimum_size = PENCIL
	_row.add_child(_name)
	_row.add_child(_pencil)
	add_child(_row)
	_row.size = Vector2(WIDTH, 24.0)
	await get_tree().process_frame


func test_what_follows_a_name_sits_right_after_its_words() -> void:
	assert_float(_name.size.x).is_between(1.0, WIDTH / 2.0)
	assert_float(_pencil.position.x).is_equal(_name.size.x + _row.gap)


func test_a_name_too_long_for_the_room_is_cut_and_what_follows_stays_in_the_row() -> void:
	_name.text = "A name that goes on for much longer than the row it is shown in has room for"
	_row.queue_sort()
	await get_tree().process_frame

	assert_float(_pencil.position.x + _pencil.size.x).is_equal(WIDTH)
	assert_float(_name.size.x).is_equal(WIDTH - PENCIL.x - _row.gap)


func test_a_name_asks_for_no_room_however_long() -> void:
	var before: float = _row.get_combined_minimum_size().x

	_name.text = "A name that goes on for much longer than the row it is shown in has room for"

	assert_float(_row.get_combined_minimum_size().x).is_equal(before)
	assert_float(before).is_equal(PENCIL.x + _row.gap)


func test_what_expands_takes_the_room_that_is_left() -> void:
	var field := Control.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_child(field)
	_row.move_child(field, 1)
	await get_tree().process_frame

	assert_float(field.size.x).is_equal(WIDTH - _name.size.x - PENCIL.x - _row.gap * 2.0)
	assert_float(_pencil.position.x + _pencil.size.x).is_equal(WIDTH)


func test_a_part_that_is_hidden_takes_no_room() -> void:
	_name.visible = false
	await get_tree().process_frame

	assert_float(_pencil.position.x).is_equal(0.0)
