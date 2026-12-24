extends GdUnitTestSuite
## UiSteps: the steps of something done in order, with the one it is at. It takes the room
## its steps need. ARC-21.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

var _stage: UiStage
var _steps: UiSteps


func before_test() -> void:
	_stage = UiStage.new(self)
	_steps = UiSteps.new()
	_steps.steps = PackedStringArray(["Low tile", "High tile"])
	_stage.add(_steps)


func test_it_is_as_tall_as_the_small_control() -> void:
	var height: float = float(_stage.root.ui_theme.scales.control_sm)

	assert_float(_steps.get_combined_minimum_size().y).is_equal(height)


func test_another_step_makes_it_wider() -> void:
	var width: float = _steps.get_combined_minimum_size().x

	_steps.steps = PackedStringArray(["Low tile", "High tile", "Shape"])

	assert_float(_steps.get_combined_minimum_size().x).is_greater(width)


func test_with_no_steps_it_takes_no_width() -> void:
	_steps.steps = PackedStringArray()

	assert_float(_steps.get_combined_minimum_size().x).is_equal(0.0)


func test_it_takes_no_press() -> void:
	assert_int(_steps.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
