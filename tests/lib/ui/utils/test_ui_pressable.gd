extends GdUnitTestSuite
## UiPressable: what every control that is pressed shares. A press counts when the finger
## lifts on it. A toggle flips before it says pressed. Disabled, it takes no press and is
## faint. Filled with the ink, what is on it is in the inverse ink; on a fill of the ink
## its colours are the other way round. ARC-21, ARC-11, PLAT-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const BUTTON: PackedScene = preload("res://lib/ui/components/ui_icon_button.tscn")
const AT: Vector2 = Vector2(100.0, 100.0)
const FAR: Vector2 = Vector2(300.0, 400.0)

var _stage: UiStage
var _button: UiPressable
var _presses: Array[bool] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_presses = []
	_button = BUTTON.instantiate()
	_stage.add(_button, AT, true)
	_button.pressed.connect(func() -> void: _presses.append(_button.is_on))
	await get_tree().process_frame


func test_a_finger_down_on_it_holds_it() -> void:
	var holds: Array[bool] = []
	_button.held.connect(func(is_held: bool) -> void: holds.append(is_held))

	_stage.screen.press(0, _stage.centre_of(_button))
	_stage.screen.release(0)

	assert_array(holds).is_equal([true, false])


func test_under_a_finger_it_is_filled_with_the_ink() -> void:
	_stage.screen.press(0, _stage.centre_of(_button))

	assert_bool(_stage.background_of(_button).is_equal_approx(_stage.scheme.ink)).is_true()
	var content: Color = _button.get_content_color()
	assert_bool(content.is_equal_approx(_stage.scheme.ink_inverse)).is_true()


func test_the_finger_lifted_its_fill_is_gone() -> void:
	var rest: Color = _stage.background_of(_button)

	_stage.screen.tap(0, _stage.centre_of(_button))

	assert_object(_stage.background_of(_button)).is_equal(rest)


func test_a_press_that_is_not_a_toggle_leaves_it_off() -> void:
	_stage.tap(_button)

	assert_array(_presses).is_equal([false])


func test_a_toggle_is_on_when_it_says_pressed() -> void:
	_button.is_toggle = true

	_stage.tap(_button)
	_stage.tap(_button)

	assert_array(_presses).is_equal([true, false])


func test_disabled_it_takes_no_press() -> void:
	_button.is_disabled = true

	_stage.tap(_button)

	assert_array(_presses).is_empty()


func test_disabled_it_is_faint() -> void:
	_button.is_disabled = true

	assert_object(_button.get_content_color()).is_equal(_stage.scheme.ink_faint)
	assert_object(_stage.border_of(_button)).is_equal(_stage.scheme.ink_faint)


func test_enabled_again_it_takes_presses() -> void:
	_button.is_disabled = true
	_button.is_disabled = false

	_stage.tap(_button)

	assert_int(_presses.size()).is_equal(1)


func test_on_it_is_filled_with_the_ink() -> void:
	_button.is_on = true

	assert_bool(_button.is_filled()).is_true()
	assert_object(_stage.background_of(_button)).is_equal(_stage.scheme.ink)
	assert_object(_button.get_content_color()).is_equal(_stage.scheme.ink_inverse)


func test_an_ink_kind_is_filled_at_rest() -> void:
	_button.kind = UiPressable.Kind.INK

	assert_object(_stage.background_of(_button)).is_equal(_stage.scheme.ink)


func test_a_danger_kind_is_filled_with_the_danger_colour() -> void:
	_button.kind = UiPressable.Kind.DANGER

	assert_object(_stage.background_of(_button)).is_equal(_stage.scheme.danger)


func test_a_surface_kind_is_an_outline_over_the_inverse_ink() -> void:
	_button.kind = UiPressable.Kind.SURFACE

	assert_object(_stage.background_of(_button)).is_equal(_stage.scheme.ink_inverse)
	assert_bool(_button.is_filled()).is_false()


func test_a_bare_kind_has_no_border_at_rest() -> void:
	_button.kind = UiPressable.Kind.BARE

	assert_float(_stage.border_of(_button).a).is_equal(0.0)


func test_under_the_pointer_it_says_hovered() -> void:
	var hovers: Array[bool] = []
	_button.hovered.connect(func(is_hovered: bool) -> void: hovers.append(is_hovered))

	_stage.point_at(_stage.centre_of(_button))
	_stage.point_at(FAR)

	assert_array(hovers).is_equal([true, false])
	assert_bool(_button.is_lit()).is_false()


func test_under_the_pointer_it_is_filled_with_the_hover_colour() -> void:
	_stage.scheme.background = Color(1.0, 1.0, 1.0, 0.0)
	_stage.scheme.hover = Color(1.0, 1.0, 1.0, 0.2)
	_stage.scheme.emit_changed()

	_stage.point_at(_stage.centre_of(_button))

	assert_object(_stage.background_of(_button)).is_equal(_stage.scheme.hover)


func test_smaller_than_a_fingertip_it_is_pressed_a_little_outside_it() -> void:
	_button.min_press_size = _button.size.y + 20.0

	_stage.screen.tap(0, _stage.centre_of(_button) + Vector2(0.0, _button.size.y / 2.0 + 8.0))

	assert_int(_presses.size()).is_equal(1)


func test_it_is_pressed_with_nothing_wired() -> void:
	var alone: UiPressable = auto_free(BUTTON.instantiate())
	var presses: Array[bool] = []
	alone.pressed.connect(func() -> void: presses.append(true))
	alone.position = FAR
	add_child(alone)

	_stage.screen.tap(0, alone.get_global_rect().get_center())

	assert_int(presses.size()).is_equal(1)


func test_told_to_fill_under_the_pointer_it_fills_with_the_ink() -> void:
	_button.hover_fill = 1.0

	_stage.point_at(_stage.centre_of(_button))

	assert_float(_button.get_fill()).is_equal(1.0)
	assert_bool(_stage.background_of(_button).is_equal_approx(_stage.scheme.ink)).is_true()
	var inverse: Color = UiThemeConfig.ink_in(_button, UiThemeConfig.INK_INVERSE)
	assert_bool(_button.get_content_color().is_equal_approx(inverse)).is_true()


func test_on_something_filled_with_the_ink_it_is_drawn_in_the_inverse() -> void:
	var inverse: Color = UiThemeConfig.ink_in(_button, UiThemeConfig.INK_INVERSE)

	_button.on_ink = 1.0

	assert_bool(_button.get_content_color().is_equal_approx(inverse)).is_true()
