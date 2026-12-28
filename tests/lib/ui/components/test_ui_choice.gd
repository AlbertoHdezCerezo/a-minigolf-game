extends GdUnitTestSuite
## UiChoice: one of a few options, each a button. A press on another option picks it and
## says so; a press on the picked one is said apart; an option picked from code says nothing.
## Options given later are made again. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const CHOICE: PackedScene = preload("res://lib/ui/components/ui_choice.tscn")
const AT: Vector2 = Vector2(40.0, 100.0)

var _stage: UiStage
var _choice: UiChoice
var _picks: Array[int] = []
var _presses_again: Array[int] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_picks = []
	_presses_again = []
	_choice = CHOICE.instantiate()
	_choice.options = PackedStringArray(["Floor", "Walls", "Edges"])
	_stage.add(_choice, AT)
	_choice.picked.connect(func(index: int) -> void: _picks.append(index))
	_choice.pressed_again.connect(func(index: int) -> void: _presses_again.append(index))
	await get_tree().process_frame


func test_its_first_option_is_picked() -> void:
	assert_bool(_choice.get_button(0).is_on).is_true()
	assert_bool(_choice.get_button(1).is_on).is_false()


func test_a_press_on_another_option_picks_it() -> void:
	_stage.tap(_choice.get_button(2))

	assert_array(_picks).is_equal([2])
	assert_int(_choice.picked_index).is_equal(2)
	assert_bool(_choice.get_button(2).is_on).is_true()
	assert_bool(_choice.get_button(0).is_on).is_false()


func test_a_press_on_the_picked_option_is_said_apart_and_keeps_it() -> void:
	_stage.tap(_choice.get_button(0))

	assert_array(_presses_again).is_equal([0])
	assert_array(_picks).is_empty()
	assert_bool(_choice.get_button(0).is_on).is_true()


func test_an_option_picked_from_code_says_nothing() -> void:
	_choice.picked_index = 1

	assert_array(_picks).is_empty()
	assert_array(_presses_again).is_empty()
	assert_bool(_choice.get_button(1).is_on).is_true()


func test_options_given_later_are_pressed_too() -> void:
	_choice.options = PackedStringArray(["One", "Two"])
	await get_tree().process_frame
	await get_tree().process_frame

	_stage.tap(_choice.get_button(1))

	assert_array(_picks).is_equal([1])


func test_an_option_with_only_an_icon_is_an_icon_button() -> void:
	_choice.options = PackedStringArray()
	_choice.icons = [PlaceholderTexture2D.new(), PlaceholderTexture2D.new()]
	_choice.hints = PackedStringArray(["Search", "Mark"])

	assert_object(_choice.get_button(1)).is_instanceof(UiIconButton)
	assert_str(_choice.get_button(1).hint).is_equal("Mark")
