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
	assert_object(_switch.get_fill_rect()).is_equal(Rect2(Vector2.ZERO, _switch.size))


func test_a_second_press_turns_it_off() -> void:
	_stage.tap(_switch)

	_stage.tap(_switch)

	assert_array(_toggles).is_equal([true, false])


func test_a_setting_given_from_code_says_nothing() -> void:
	_switch.is_on = true

	assert_array(_toggles).is_empty()
	assert_bool(_switch.is_filled()).is_true()


func test_its_knob_is_round_and_on_the_left_while_it_is_off() -> void:
	var knob: Rect2 = _switch.get_knob_rect()

	assert_float(knob.size.x).is_equal_approx(knob.size.y, 0.001)
	assert_float(knob.position.x).is_equal_approx(_switch.knob_inset, 0.001)


func test_off_it_has_no_fill() -> void:
	assert_object(_switch.get_fill_rect()).is_equal(Rect2())


func test_on_its_knob_is_at_the_right() -> void:
	_switch.is_on = true

	var knob: Rect2 = _switch.get_knob_rect()
	assert_float(knob.end.x).is_equal_approx(_switch.size.x - _switch.knob_inset, 0.001)


func test_under_a_finger_its_knob_is_wider_and_stays_inside() -> void:
	_stage.screen.press(0, _stage.centre_of(_switch))

	var knob: Rect2 = _switch.get_knob_rect()
	assert_float(knob.size.x).is_greater(knob.size.y)
	assert_float(knob.position.x).is_equal_approx(_switch.knob_inset, 0.001)


func test_it_is_wider_than_it_is_tall() -> void:
	var height: float = float(_stage.root.ui_theme.scales.control_sm)

	assert_float(_switch.size.y).is_equal(height)
	assert_float(_switch.size.x).is_equal(roundf(height * _switch.width_share))


func test_one_that_starts_on_does_not_slide_there() -> void:
	var on: UiSwitch = SWITCH.instantiate()
	on.is_on = true
	UiStage.new(self, true).add(on, AT, true)
	await get_tree().process_frame

	assert_object(on.get_fill_rect()).is_equal(Rect2(Vector2.ZERO, on.size))
