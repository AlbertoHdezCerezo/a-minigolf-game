extends GdUnitTestSuite
## LevelEditorBiomeSlider: a press moves its knob there, a drag moves it along, and its track
## shows the colours it is given.

var _slider: LevelEditorBiomeSlider
var _values: Array[float]
var _grabs: Array[bool]


func before_test() -> void:
	_slider = auto_free(LevelEditorBiomeSlider.new())
	_slider.position = Vector2(40.0, 60.0)
	_slider.max_value = 100.0
	_slider.step = 1.0
	add_child(_slider)
	_values = []
	_grabs = []
	_slider.value_changed.connect(func(value: float) -> void: _values.append(value))
	_slider.grabbed.connect(func() -> void: _grabs.append(true))


func test_it_is_as_big_as_its_design() -> void:
	assert_vector(_slider.size).is_equal(Vector2(112.0, 22.0))


func test_a_press_moves_the_knob_there() -> void:
	_press(28.0, true)

	assert_float(_slider.value).is_equal(25.0)
	assert_array(_values).is_equal([25.0])
	assert_vector(_slider.get_knob_position()).is_equal(Vector2(28.0, 11.0))


func test_a_drag_moves_the_knob_along_until_it_is_let_go() -> void:
	_press(28.0, true)
	_move(56.0)
	_move(300.0)
	assert_array(_values).is_equal([25.0, 50.0, 100.0])

	_press(300.0, false)
	_move(0.0)

	assert_float(_slider.value).is_equal(100.0)


func test_a_move_without_a_press_changes_nothing() -> void:
	_move(56.0)

	assert_array(_values).is_empty()


func test_a_press_is_told_even_when_it_moves_nothing() -> void:
	_press(0.0, true)

	assert_array(_values).is_empty()
	assert_array(_grabs).is_equal([true])


func test_the_knob_stops_on_the_steps_of_the_slider() -> void:
	_slider.min_value = -10.0
	_slider.max_value = 10.0
	_slider.step = 5.0

	_press(70.0, true)

	assert_float(_slider.value).is_equal(5.0)


func test_the_track_fades_through_its_colours() -> void:
	_slider.track = [Color.BLACK, Color.RED, Color.WHITE]

	assert_that(_slider.get_track_color(0.0)).is_equal(Color.BLACK)
	assert_that(_slider.get_track_color(0.25)).is_equal(Color(0.5, 0.0, 0.0))
	assert_that(_slider.get_track_color(0.5)).is_equal(Color.RED)
	assert_that(_slider.get_track_color(1.0)).is_equal(Color.WHITE)
	assert_that(_slider.get_track_color(2.0)).is_equal(Color.WHITE)


func test_a_track_of_one_colour_is_that_colour_all_along() -> void:
	_slider.track = [Color.BLUE]

	assert_that(_slider.get_track_color(0.7)).is_equal(Color.BLUE)


## Presses or lets go of the left button [param x] along the slider.
func _press(x: float, is_pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if is_pressed else 0
	event.position = _slider.global_position + Vector2(x, 11.0)
	event.global_position = event.position
	get_viewport().push_input(event, true)


## Moves the pointer to [param x] along the slider.
func _move(x: float) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _slider.global_position + Vector2(x, 11.0)
	event.global_position = event.position
	get_viewport().push_input(event, true)
