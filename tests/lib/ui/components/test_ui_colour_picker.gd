extends GdUnitTestSuite
## UiColourPicker: edits one colour by its code, by a slider each for its hue, saturation
## and light, or from a palette. A whole drag is one change, or none when it is called
## off. A grey keeps its hue. A colour given from code says nothing. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const PICKER: PackedScene = preload("res://lib/ui/components/ui_colour_picker.tscn")
const AT: Vector2 = Vector2(20.0, 100.0)
const CORAL: Color = Color("#E58A6C")
const NAVY: Color = Color("#2A2F4A")
const NEAR: float = 0.01

var _stage: UiStage
var _picker: UiColourPicker
var _changes: Array[Color] = []
var _ends: Array[bool] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_changes = []
	_ends = []
	_picker = PICKER.instantiate()
	_picker.colour = CORAL
	_picker.palette = PackedColorArray([CORAL, NAVY])
	_picker.custom_minimum_size = Vector2(320.0, 0.0)
	_stage.add(_picker, AT)
	_picker.colour_changed.connect(func(colour: Color) -> void: _changes.append(colour))
	_picker.drag_ended.connect(func(is_kept: bool) -> void: _ends.append(is_kept))
	await get_tree().process_frame
	await get_tree().process_frame


func test_a_colour_comes_back_from_its_hue_saturation_and_light() -> void:
	var parts: Vector3 = UiColourPicker.to_hsl(CORAL)

	var back: Color = UiColourPicker.from_hsl(parts.x, parts.y, parts.z)

	assert_bool(back.is_equal_approx(CORAL)).is_true()


func test_pure_red_is_fully_saturated_at_half_light() -> void:
	var parts: Vector3 = UiColourPicker.to_hsl(Color.RED)

	assert_float(parts.y).is_equal_approx(1.0, NEAR)
	assert_float(parts.z).is_equal_approx(0.5, NEAR)


func test_no_light_is_black_and_all_of_it_white() -> void:
	assert_object(UiColourPicker.from_hsl(0.3, 0.8, 0.0)).is_equal(Color.BLACK)
	assert_bool(UiColourPicker.from_hsl(0.3, 0.8, 1.0).is_equal_approx(Color.WHITE)).is_true()


func test_it_shows_the_code_of_its_colour() -> void:
	assert_str(_picker.get_code()).is_equal("#E58A6C")
	assert_str(_code().text).is_equal("#E58A6C")


func test_its_sliders_are_where_its_colour_is() -> void:
	var parts: Vector3 = UiColourPicker.to_hsl(CORAL)

	assert_float(_slider("Hue").value).is_equal_approx(parts.x, NEAR)
	assert_float(_slider("Saturation").value).is_equal_approx(parts.y, NEAR)
	assert_float(_slider("Light").value).is_equal_approx(parts.z, NEAR)


func test_a_colour_given_from_code_says_nothing() -> void:
	_picker.colour = NAVY

	assert_array(_changes).is_empty()
	assert_str(_code().text).is_equal("#2A2F4A")


func test_a_drag_on_a_slider_changes_the_colour() -> void:
	var light: UiSlider = _slider("Light")

	_stage.screen.press(0, light.get_global_rect().position + Vector2(light.knob_size / 2.0, 4.0))
	_stage.screen.release(0)

	assert_object(_picker.colour).is_equal(Color.BLACK)
	assert_object(_changes[-1]).is_equal(Color.BLACK)
	assert_array(_ends).is_equal([true])


func test_a_drag_called_off_puts_the_colour_back() -> void:
	var light: UiSlider = _slider("Light")
	_stage.screen.press(0, light.get_global_rect().position + Vector2(light.knob_size / 2.0, 4.0))

	_stage.screen.cancel(0)

	assert_bool(_picker.colour.is_equal_approx(CORAL)).is_true()
	assert_array(_ends).is_equal([false])


func test_the_hue_dragged_to_its_far_end_stays_there() -> void:
	var hue: UiSlider = _slider("Hue")

	_stage.screen.press(0, hue.get_global_rect().end - Vector2(20.0, 4.0))
	_stage.screen.drag(0, hue.get_global_rect().end + Vector2(40.0, -4.0))

	assert_float(hue.value).is_equal(1.0)


func test_a_grey_keeps_its_hue() -> void:
	var hue: float = _slider("Hue").value
	var saturation: UiSlider = _slider("Saturation")

	_stage.screen.tap(
		0, saturation.get_global_rect().position + Vector2(saturation.knob_size / 2.0, 4.0)
	)

	assert_float(_picker.colour.s).is_equal_approx(0.0, NEAR)
	assert_float(_slider("Hue").value).is_equal_approx(hue, NEAR)


func test_a_code_typed_in_changes_the_colour() -> void:
	_code().submitted.emit("#2a2f4a")

	assert_bool(_picker.colour.is_equal_approx(NAVY)).is_true()
	assert_int(_changes.size()).is_equal(1)


func test_a_code_that_is_no_colour_is_refused() -> void:
	_code().submitted.emit("#zzz")

	assert_bool(_picker.colour.is_equal_approx(CORAL)).is_true()
	assert_bool(_code().is_refused).is_true()
	assert_str(_code().text).is_equal("#E58A6C")
	assert_array(_changes).is_empty()


func test_a_swatch_of_its_palette_gives_its_colour() -> void:
	var swatch: UiColourSwatch = _palette().get_child(1)

	_stage.tap(swatch)

	assert_bool(_picker.colour.is_equal_approx(NAVY)).is_true()
	assert_int(_changes.size()).is_equal(1)
	assert_bool(swatch.is_picked).is_true()


func test_with_no_palette_it_shows_none() -> void:
	_picker.palette = PackedColorArray()

	assert_bool(_palette().visible).is_false()


func _code() -> UiTextField:
	return _picker.get_node("%Code")


func _slider(named: String) -> UiSlider:
	return _picker.get_node("%" + named)


func _palette() -> HBoxContainer:
	return _picker.get_node("%Palette")
