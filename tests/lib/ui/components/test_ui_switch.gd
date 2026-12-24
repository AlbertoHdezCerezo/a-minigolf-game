extends GdUnitTestSuite
## UiSwitch: on or off. A press flips it and says so; a setting given from code says
## nothing. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const SWITCH: PackedScene = preload("res://lib/ui/components/ui_switch.tscn")
const AT: Vector2 = Vector2(100.0, 100.0)

var _stage: UiStage
var _switch: UiSwitch
var _toggles: Array[bool] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_toggles = []
	_switch = SWITCH.instantiate()
	_stage.add(_switch, AT, true)
	_switch.toggled.connect(func(is_on: bool) -> void: _toggles.append(is_on))
	await get_tree().process_frame


func test_it_starts_off_as_an_outline() -> void:
	assert_bool(_switch.is_on).is_false()
	assert_bool(_switch.is_filled()).is_false()


func test_a_press_turns_it_on() -> void:
	_stage.tap(_switch)

	assert_array(_toggles).is_equal([true])
	assert_object(_stage.background_of(_switch)).is_equal(_stage.scheme.ink)


func test_a_second_press_turns_it_off() -> void:
	_stage.tap(_switch)

	_stage.tap(_switch)

	assert_array(_toggles).is_equal([true, false])


func test_a_setting_given_from_code_says_nothing() -> void:
	_switch.is_on = true

	assert_array(_toggles).is_empty()
	assert_bool(_switch.is_filled()).is_true()


func test_it_is_wider_than_it_is_tall() -> void:
	var height: float = float(_stage.root.ui_theme.scales.control_sm)

	assert_float(_switch.size.y).is_equal(height)
	assert_float(_switch.size.x).is_equal(roundf(height * _switch.width_share))
