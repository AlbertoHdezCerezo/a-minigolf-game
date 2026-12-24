extends GdUnitTestSuite
## UiSearchField: a text field that filters. Its cross shows while it holds words and
## clears them; Esc clears it first, and lets go of the focus when it is empty. ARC-21.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const FIELD: PackedScene = preload("res://lib/ui/components/ui_search_field.tscn")
const AT: Vector2 = Vector2(40.0, 100.0)

var _stage: UiStage
var _field: UiSearchField
var _edits: Array[String] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_edits = []
	_field = FIELD.instantiate()
	_stage.add(_field, AT)
	_field.text_edited.connect(func(text: String) -> void: _edits.append(text))
	await get_tree().process_frame


func test_empty_it_shows_no_cross() -> void:
	assert_bool(_clear().visible).is_false()


func test_with_words_it_shows_its_cross() -> void:
	_type("ramp")

	assert_bool(_clear().visible).is_true()


func test_its_cross_clears_it_and_says_so() -> void:
	_type("ramp")
	await get_tree().process_frame

	_stage.tap(_clear())

	assert_str(_field.text).is_equal("")
	assert_array(_edits).is_equal(["ramp", ""])
	assert_bool(_clear().visible).is_false()


func test_esc_clears_it_first() -> void:
	_field.start_typing()
	_type("ramp")

	_stage.press_action(&"ui_cancel")

	assert_str(_field.text).is_equal("")
	assert_bool(_field.is_typing()).is_true()


func test_a_second_esc_leaves_it_cleared() -> void:
	_field.start_typing()
	_type("ramp")
	_stage.press_action(&"ui_cancel")

	_stage.press_action(&"ui_cancel")

	assert_str(_field.text).is_equal("")
	assert_bool(_field.is_typing()).is_false()


func test_words_given_from_code_show_its_cross() -> void:
	_field.text = "ramp"

	assert_bool(_clear().visible).is_true()
	assert_array(_edits).is_empty()


func test_esc_on_an_empty_field_lets_go_of_the_focus() -> void:
	_field.start_typing()

	_stage.press_action(&"ui_cancel")

	assert_bool(_field.is_typing()).is_false()


func _clear() -> UiIconButton:
	return _field.get_node("%Clear")


func _type(text: String) -> void:
	var line: LineEdit = _field.get_node("%Line")
	line.text = text
	line.text_changed.emit(text)
