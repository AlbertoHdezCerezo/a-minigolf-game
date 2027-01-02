extends GdUnitTestSuite
## UiToolbar: a row or a column of buttons, each turned on and off by itself. A press says
## which changed; one turned on from code says nothing. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const TOOLBAR: PackedScene = preload("res://lib/ui/components/ui_toolbar.tscn")
const AT: Vector2 = Vector2(40.0, 100.0)

var _stage: UiStage
var _toolbar: UiToolbar
var _toggles: Array[Array] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_toggles = []
	_toolbar = TOOLBAR.instantiate()
	_toolbar.options = PackedStringArray(["Grey", "Numbers", "Glass"])
	_toolbar.is_joined = false
	_stage.add(_toolbar, AT)
	_toolbar.toggled.connect(func(index: int, is_on: bool) -> void: _toggles.append([index, is_on]))
	await get_tree().process_frame


func test_a_press_turns_one_on_and_leaves_the_others() -> void:
	_toolbar.on = [true]

	_stage.tap(_toolbar.get_button(2))

	assert_array(_toggles).is_equal([[2, true]])
	assert_array(_toolbar.on).is_equal([true, false, true])
	assert_bool(_toolbar.get_button(0).is_on and _toolbar.get_button(2).is_on).is_true()


func test_a_press_on_one_that_is_on_turns_it_off() -> void:
	_toolbar.on = [true, true]

	_stage.tap(_toolbar.get_button(1))

	assert_array(_toggles).is_equal([[1, false]])
	assert_bool(_toolbar.get_button(1).is_on).is_false()


func test_one_turned_on_from_code_says_nothing() -> void:
	_toolbar.on = [false, true]

	assert_bool(_toolbar.get_button(1).is_on).is_true()
	assert_array(_toggles).is_empty()


func test_its_buttons_go_side_by_side_or_one_under_the_other() -> void:
	assert_float(_toolbar.get_button(1).position.x).is_greater(0.0)
	assert_float(_toolbar.get_button(1).position.y).is_equal(0.0)

	_toolbar.is_vertical = true
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(_toolbar.get_button(1).position.x).is_equal(0.0)
	assert_float(_toolbar.get_button(1).position.y).is_greater(0.0)


func test_an_option_with_only_an_icon_is_an_icon_button() -> void:
	_toolbar.options = PackedStringArray()
	_toolbar.icons = [PlaceholderTexture2D.new(), PlaceholderTexture2D.new()]
	_toolbar.hints = PackedStringArray(["Search", "Mark"])

	assert_object(_toolbar.get_button(1)).is_instanceof(UiIconButton)
	assert_str(_toolbar.get_button(1).hint).is_equal("Mark")
