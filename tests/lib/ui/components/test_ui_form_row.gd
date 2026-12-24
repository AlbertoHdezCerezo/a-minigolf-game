extends GdUnitTestSuite
## UiFormRow: a label, the controls put in it, and a note or a problem under them. A
## problem takes the place of the note and marks the controls that can show it. The last
## control that asks to be wider takes the room left. ARC-21.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const ROW: PackedScene = preload("res://lib/ui/components/ui_form_row.tscn")
const FIELD: PackedScene = preload("res://lib/ui/components/ui_text_field.tscn")
const SWITCH: PackedScene = preload("res://lib/ui/components/ui_switch.tscn")
const WIDTH: float = 320.0

var _stage: UiStage
var _row: UiFormRow
var _field: UiTextField
var _switch: UiSwitch


func before_test() -> void:
	_stage = UiStage.new(self)
	_row = ROW.instantiate()
	_row.label = "Name"
	_row.label_width = 80.0
	_row.gap = 10
	_field = FIELD.instantiate()
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_child(_field)
	_switch = SWITCH.instantiate()
	_row.add_child(_switch)
	_stage.add(_row)
	_row.size = Vector2(WIDTH, 80.0)
	await get_tree().process_frame


func test_it_shows_its_label_in_the_quiet_ink() -> void:
	assert_str(_label().text).is_equal("Name")
	assert_object(_label().get_theme_color(UiThemeConfig.FONT_COLOR)).is_equal(
		_stage.scheme.ink_quiet
	)


func test_its_controls_are_what_was_put_in_it() -> void:
	assert_array(_row.get_controls()).is_equal([_field, _switch])


func test_its_first_control_starts_after_its_label() -> void:
	assert_float(_label().size.x).is_equal(80.0)
	assert_float(_field.position.x).is_equal(90.0)


func test_the_control_that_asks_takes_the_room_left() -> void:
	assert_float(_switch.position.x + _switch.size.x).is_equal_approx(WIDTH, 0.5)
	assert_float(_field.size.x).is_equal_approx(WIDTH - 90.0 - 10.0 - _switch.size.x, 0.5)


func test_with_no_note_it_shows_none() -> void:
	assert_bool(_note().visible).is_false()


func test_it_shows_its_note_under_its_controls() -> void:
	_row.note = "Shown in the list"
	await get_tree().process_frame

	assert_bool(_note().visible).is_true()
	assert_str(_note().text).is_equal("Shown in the list")
	assert_float(_note().position.y).is_greater_equal(_field.position.y + _field.size.y)


func test_a_problem_takes_the_place_of_the_note() -> void:
	_row.note = "Shown in the list"

	_row.problem = "That name is taken"

	assert_str(_note().text).is_equal("That name is taken")


func test_a_problem_marks_the_controls_that_can_show_it() -> void:
	_row.problem = "That name is taken"

	assert_bool(_field.is_refused).is_true()


func test_the_problem_gone_the_controls_are_no_longer_marked() -> void:
	_row.problem = "That name is taken"

	_row.problem = ""

	assert_bool(_field.is_refused).is_false()
	assert_bool(_note().visible).is_false()


func test_a_note_makes_it_taller() -> void:
	var height: float = _row.get_combined_minimum_size().y

	_row.note = "Shown in the list"

	assert_float(_row.get_combined_minimum_size().y).is_greater(height)


func _label() -> Label:
	return _row.get_node("%Label")


func _note() -> Label:
	return _row.get_node("%Note")
