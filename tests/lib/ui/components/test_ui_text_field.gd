extends GdUnitTestSuite
## UiTextField: a line to type in. Enter keeps what was typed, Esc puts the text back,
## and losing the focus keeps it. A press anywhere else lets go of the focus. Text given
## from code says nothing. ARC-21, PLAT-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const FIELD: PackedScene = preload("res://lib/ui/components/ui_text_field.tscn")
const AT: Vector2 = Vector2(40.0, 100.0)
const FAR: Vector2 = Vector2(300.0, 500.0)

var _stage: UiStage
var _field: UiTextField
var _kept: Array[String] = []
var _edits: Array[String] = []
var _cancels: Array[bool] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_kept = []
	_edits = []
	_cancels = []
	_field = FIELD.instantiate()
	_field.text = "Bridge"
	_stage.add(_field, AT)
	_field.submitted.connect(func(text: String) -> void: _kept.append(text))
	_field.text_edited.connect(func(text: String) -> void: _edits.append(text))
	_field.cancelled.connect(func() -> void: _cancels.append(true))
	await get_tree().process_frame


func test_it_shows_its_text() -> void:
	assert_str(_line().text).is_equal("Bridge")


func test_text_given_from_code_says_nothing() -> void:
	_field.text = "Harbour"

	assert_str(_line().text).is_equal("Harbour")
	assert_array(_edits).is_empty()
	assert_array(_kept).is_empty()


func test_it_is_not_typed_in_until_it_has_the_focus() -> void:
	assert_bool(_field.is_typing()).is_false()

	_field.start_typing()

	assert_bool(_field.is_typing()).is_true()


func test_typing_says_each_change() -> void:
	_field.start_typing()

	_type("Bridges")

	assert_array(_edits).is_equal(["Bridges"])
	assert_str(_field.text).is_equal("Bridges")


func test_enter_keeps_the_text_and_lets_go_of_the_focus() -> void:
	_field.start_typing()
	_type("Bridges")

	_line().text_submitted.emit("Bridges")

	assert_array(_kept).is_equal(["Bridges"])
	assert_bool(_field.is_typing()).is_false()


func test_esc_puts_the_text_back() -> void:
	_field.start_typing()
	_type("Bridges")

	_stage.press_action(&"ui_cancel")

	assert_str(_field.text).is_equal("Bridge")
	assert_str(_line().text).is_equal("Bridge")
	assert_array(_cancels).is_equal([true])
	assert_array(_kept).is_empty()
	assert_bool(_field.is_typing()).is_false()


func test_a_press_elsewhere_keeps_the_text() -> void:
	_field.start_typing()
	_type("Bridges")

	_stage.screen.tap(0, AT + FAR)

	assert_bool(_field.is_typing()).is_false()
	assert_array(_kept).is_equal(["Bridges"])


func test_a_tap_on_it_gives_it_the_focus() -> void:
	_stage.tap(_field)

	assert_bool(_field.is_typing()).is_true()


func test_a_press_on_it_keeps_the_focus() -> void:
	_field.start_typing()

	_stage.screen.press(0, _stage.centre_of(_field))

	assert_bool(_field.is_typing()).is_true()


func test_it_takes_no_more_letters_than_it_is_told() -> void:
	_field.max_length = 4

	assert_int(_line().max_length).is_equal(4)


func _line() -> LineEdit:
	return _field.get_node("%Line")


## Types [param text] in place of what the line holds, as the keyboard does.
func _type(text: String) -> void:
	_line().text = text
	_line().text_changed.emit(text)


func test_the_line_of_the_focus_shows_with_the_focus_and_goes_without_it() -> void:
	assert_float(_field.get_focus_shown()).is_equal(0.0)

	_field.start_typing()
	assert_float(_field.get_focus_shown()).is_equal(1.0)

	_line().release_focus()
	assert_float(_field.get_focus_shown()).is_equal(0.0)


func test_the_line_has_no_box_with_the_focus() -> void:
	assert_object(_line().get_theme_stylebox(&"focus")).is_instanceof(StyleBoxEmpty)


func test_a_press_on_a_control_that_goes_with_it_leaves_it_the_focus() -> void:
	var button := Control.new()
	button.size = Vector2(40.0, 40.0)
	_stage.add(button, AT + Vector2(0.0, 200.0))
	_field.add_companion(button)
	_field.start_typing()

	_stage.screen.press(0, _stage.centre_of(button))

	assert_bool(_field.is_typing()).is_true()
	assert_array(_kept).is_empty()


func test_told_to_give_up_it_puts_the_text_back_and_says_so() -> void:
	_field.start_typing()
	_field.text = "Tunnel"

	_field.give_up()

	assert_str(_field.text).is_equal("Bridge")
	assert_array(_cancels).is_equal([true])
