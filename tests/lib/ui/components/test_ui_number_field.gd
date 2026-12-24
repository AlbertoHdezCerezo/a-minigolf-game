extends GdUnitTestSuite
## UiNumberField: a number with a minus and a plus. A press steps it and says so; at an
## end that side's button is disabled; a button held down goes on stepping. A value given
## from code says nothing. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const FIELD: PackedScene = preload("res://lib/ui/components/ui_number_field.tscn")
const AT: Vector2 = Vector2(100.0, 100.0)

var _stage: UiStage
var _field: UiNumberField
var _values: Array[float] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_values = []
	_field = FIELD.instantiate()
	_field.max_value = 3.0
	_field.value = 1.0
	_field.repeat_delay = 0.1
	_field.repeat_interval = 0.02
	_stage.add(_field, AT)
	_field.value_changed.connect(func(value: float) -> void: _values.append(value))
	await get_tree().process_frame


func test_it_shows_its_value() -> void:
	assert_str(_label().text).is_equal("1")


func test_it_shows_its_unit() -> void:
	_field.suffix = "°"

	assert_str(_label().text).is_equal("1°")


func test_plus_adds_a_step() -> void:
	_stage.tap(_plus())

	assert_array(_values).is_equal([2.0])
	assert_str(_label().text).is_equal("2")


func test_minus_takes_a_step() -> void:
	_stage.tap(_minus())

	assert_array(_values).is_equal([0.0])


func test_at_its_least_minus_is_disabled() -> void:
	_field.value = 0.0

	assert_bool(_minus().is_disabled).is_true()
	assert_bool(_plus().is_disabled).is_false()


func test_at_its_most_plus_is_disabled() -> void:
	_field.value = 3.0

	assert_bool(_plus().is_disabled).is_true()


func test_a_value_given_from_code_says_nothing() -> void:
	_field.value = 2.0

	assert_array(_values).is_empty()


func test_it_is_written_with_the_decimals_it_is_told() -> void:
	_field.decimals = 2
	_field.value = 1.5

	assert_str(_field.get_value_text()).is_equal("1.50")


func test_a_button_held_down_goes_on_stepping() -> void:
	_stage.screen.press(0, _stage.centre_of(_plus()))

	_repeat().timeout.emit()

	assert_array(_values).is_equal([2.0])
	assert_bool(_repeat().is_stopped()).is_false()


func test_the_lift_after_it_stepped_by_itself_steps_no_more() -> void:
	_stage.screen.press(0, _stage.centre_of(_plus()))
	_repeat().timeout.emit()

	_stage.screen.release(0)

	assert_array(_values).is_equal([2.0])
	assert_bool(_repeat().is_stopped()).is_true()


func test_held_to_its_end_it_stops_stepping() -> void:
	_stage.screen.press(0, _stage.centre_of(_plus()))
	_repeat().timeout.emit()

	_repeat().timeout.emit()

	assert_array(_values).is_equal([2.0, 3.0])
	assert_bool(_repeat().is_stopped()).is_true()


func _repeat() -> Timer:
	return _field.get_node("%Repeat")


func _label() -> Label:
	return _field.get_node("%Value")


func _plus() -> UiIconButton:
	return _field.get_node("%Plus")


func _minus() -> UiIconButton:
	return _field.get_node("%Minus")
