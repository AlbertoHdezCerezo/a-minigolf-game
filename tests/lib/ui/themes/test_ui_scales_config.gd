extends GdUnitTestSuite
## UiScalesConfig: each step of a scale gives its own value, and the full radius is larger
## than a screen. ARC-20.

## The long side of the largest screen the game is made for, in pixels (PLAT-07).
const LONGEST_SCREEN: float = 2622.0

var _scales: UiScalesConfig


func before_test() -> void:
	_scales = UiScalesConfig.new()
	_scales.text_xs = 1
	_scales.text_sm = 2
	_scales.text_md = 3
	_scales.text_lg = 4
	_scales.text_xl = 5
	_scales.space_xs = 11
	_scales.space_sm = 12
	_scales.space_md = 13
	_scales.space_lg = 14
	_scales.space_xl = 15
	_scales.radius_sm = 21.0
	_scales.radius_md = 22.0
	_scales.duration_fast = 0.1
	_scales.duration_normal = 0.2
	_scales.duration_slow = 0.3


func test_each_step_of_the_type_scale_gives_its_size() -> void:
	var sizes: Array[int] = []
	for step: UiScalesConfig.TextSize in UiScalesConfig.TextSize.values():
		sizes.append(_scales.text_size(step))

	assert_array(sizes).is_equal([1, 2, 3, 4, 5])


func test_each_step_of_the_space_scale_gives_its_space() -> void:
	var spaces: Array[int] = []
	for step: UiScalesConfig.Space in UiScalesConfig.Space.values():
		spaces.append(_scales.space(step))

	assert_array(spaces).is_equal([11, 12, 13, 14, 15])


func test_each_step_of_the_radii_gives_its_radius() -> void:
	assert_float(_scales.radius(UiScalesConfig.Radius.SM)).is_equal(21.0)
	assert_float(_scales.radius(UiScalesConfig.Radius.MD)).is_equal(22.0)


func test_the_full_radius_is_larger_than_a_screen() -> void:
	assert_float(_scales.radius(UiScalesConfig.Radius.FULL)).is_greater(LONGEST_SCREEN)


func test_each_step_of_the_durations_gives_its_time() -> void:
	var times: Array[float] = []
	for step: UiScalesConfig.Duration in UiScalesConfig.Duration.values():
		times.append(_scales.duration(step))

	assert_array(times).is_equal([0.1, 0.2, 0.3])


func test_each_step_of_the_control_scale_gives_its_height() -> void:
	_scales.control_sm = 31
	_scales.control_md = 32
	_scales.control_lg = 33
	var heights: Array[int] = []
	for step: UiScalesConfig.ControlSize in UiScalesConfig.ControlSize.values():
		heights.append(_scales.control_size(step))

	assert_array(heights).is_equal([31, 32, 33])
