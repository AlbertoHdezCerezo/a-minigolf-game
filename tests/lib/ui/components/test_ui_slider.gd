extends GdUnitTestSuite
## UiSlider: a value on a track. A press moves the knob there, a drag moves it along, and
## a drag called off puts the value back. It moves in its steps and stays in its range. A
## value given from code says nothing. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const SLIDER: PackedScene = preload("res://lib/ui/components/ui_slider.tscn")
const AT: Vector2 = Vector2(40.0, 100.0)
const WIDTH: float = 212.0

var _stage: UiStage
var _slider: UiSlider
var _values: Array[float] = []
var _ends: Array[bool] = []
var _starts: Array[bool] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_values = []
	_ends = []
	_starts = []
	_slider = SLIDER.instantiate()
	_slider.max_value = 10.0
	_slider.value = 2.0
	_stage.add(_slider, AT)
	_slider.size = Vector2(WIDTH, 24.0)
	_slider.value_changed.connect(func(value: float) -> void: _values.append(value))
	_slider.drag_started.connect(func() -> void: _starts.append(true))
	_slider.drag_ended.connect(func(is_kept: bool) -> void: _ends.append(is_kept))


func test_its_knob_is_where_its_value_is() -> void:
	var room: float = WIDTH - _slider.knob_size

	assert_float(_slider.get_knob_x()).is_equal_approx(_slider.knob_size / 2.0 + room * 0.2, 0.01)


func test_over_a_track_of_colours_its_wider_knob_stays_inside_it() -> void:
	_slider.track = Gradient.new()
	_slider.value = _slider.max_value

	assert_float(_slider.get_knob_x()).is_equal_approx(WIDTH - _slider.colour_knob_size / 2.0, 0.01)


func test_a_press_moves_the_knob_there() -> void:
	_stage.screen.press(0, _at(5.0))

	assert_array(_starts).is_equal([true])
	assert_float(_slider.value).is_equal_approx(5.0, 0.01)
	assert_int(_values.size()).is_equal(1)


func test_a_drag_moves_it_along() -> void:
	_stage.screen.press(0, _at(5.0))

	_stage.screen.drag(0, _at(8.0))
	_stage.screen.release(0)

	assert_float(_slider.value).is_equal_approx(8.0, 0.01)
	assert_array(_ends).is_equal([true])


func test_a_drag_past_its_end_stops_at_the_end() -> void:
	_stage.screen.press(0, _at(5.0))

	_stage.screen.drag(0, _at(10.0) + Vector2(200.0, 0.0))

	assert_float(_slider.value).is_equal(10.0)


func test_a_drag_called_off_puts_the_value_back() -> void:
	_stage.screen.press(0, _at(5.0))
	_stage.screen.drag(0, _at(8.0))

	_stage.screen.cancel(0)

	assert_float(_slider.value).is_equal(2.0)
	assert_array(_ends).is_equal([false])


func test_it_moves_in_its_steps() -> void:
	_slider.step = 2.0

	_stage.screen.press(0, _at(4.6))

	assert_float(_slider.value).is_equal(4.0)


func test_a_value_given_from_code_says_nothing() -> void:
	_slider.value = 7.0

	assert_array(_values).is_empty()


func test_a_value_out_of_its_range_is_brought_in() -> void:
	_slider.value = 40.0

	assert_float(_slider.value).is_equal(10.0)


func test_disabled_it_is_not_moved() -> void:
	_slider.is_disabled = true

	_stage.screen.press(0, _at(5.0))

	assert_float(_slider.value).is_equal(2.0)
	assert_array(_starts).is_empty()


## Returns where on the screen the knob is at [param value].
func _at(value: float) -> Vector2:
	var room: float = WIDTH - _slider.knob_size
	return AT + Vector2(_slider.knob_size / 2.0 + room * value / 10.0, 12.0)
