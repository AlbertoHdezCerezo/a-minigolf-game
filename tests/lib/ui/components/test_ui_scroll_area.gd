extends GdUnitTestSuite
## UiScrollArea: a box whose content scrolls under a finger. What is inside it is still
## pressed; a drag along its way scrolls it and calls that press off; a control that keeps
## its drags is left alone. What it has scrolled out of sight is not pressed. ARC-21,
## ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const AREA: PackedScene = preload("res://lib/ui/components/ui_scroll_area.tscn")
const BUTTON: PackedScene = preload("res://lib/ui/components/ui_button.tscn")
const SLIDER: PackedScene = preload("res://lib/ui/components/ui_slider.tscn")
const AT: Vector2 = Vector2(40.0, 100.0)
const SIZE: Vector2 = Vector2(240.0, 120.0)
const FAR: Vector2 = Vector2(0.0, 400.0)

var _stage: UiStage
var _area: UiScrollArea
var _button: UiButton
var _slider: UiSlider
var _presses: Array[bool] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_presses = []
	_area = AREA.instantiate()
	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(200.0, 600.0)
	_area.add_child(content)
	_button = BUTTON.instantiate()
	_button.text = "Inside"
	content.add_child(_button)
	_slider = SLIDER.instantiate()
	content.add_child(_slider)
	_stage.add(_area, AT)
	_area.size = SIZE
	_button.pressed.connect(func() -> void: _presses.append(true))
	await get_tree().process_frame
	await get_tree().process_frame


func test_what_is_inside_it_is_pressed() -> void:
	_stage.tap(_button)

	assert_int(_presses.size()).is_equal(1)


func test_it_scrolls_up_and_down() -> void:
	assert_int(_area.vertical_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_AUTO)
	assert_int(_area.horizontal_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_DISABLED)


func test_sideways_it_scrolls_only_sideways() -> void:
	_area.is_sideways = true

	assert_int(_area.vertical_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_DISABLED)
	assert_int(_area.horizontal_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_AUTO)


func test_a_drag_along_its_way_scrolls_it() -> void:
	var start: Vector2 = AT + Vector2(120.0, 100.0)
	_stage.screen.press(0, start)

	_stage.screen.drag(0, start - Vector2(0.0, 50.0))
	_stage.screen.drag(0, start - Vector2(0.0, 70.0))

	assert_int(_area.scroll_vertical).is_equal(70)


func test_the_wheel_scrolls_it() -> void:
	var at: Vector2 = _button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = at
	wheel.global_position = at

	get_viewport().push_input(move, true)
	get_viewport().push_input(wheel, true)

	assert_int(_area.scroll_vertical).is_equal(roundi(UiScrollArea.WHEEL_STEP))


func test_without_its_bar_it_has_none_and_a_drag_still_scrolls_it() -> void:
	_area.has_bar = false

	var start: Vector2 = AT + Vector2(120.0, 100.0)
	_stage.screen.press(0, start)
	_stage.screen.drag(0, start - Vector2(0.0, 50.0))
	_stage.screen.drag(0, start - Vector2(0.0, 70.0))

	assert_int(_area.vertical_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_SHOW_NEVER)
	assert_int(_area.scroll_vertical).is_equal(70)


func test_a_small_wobble_does_not_scroll_it() -> void:
	var start: Vector2 = AT + Vector2(120.0, 100.0)
	_stage.screen.press(0, start)

	_stage.screen.drag(0, start - Vector2(0.0, _area.drag_distance - 1.0))

	assert_int(_area.scroll_vertical).is_equal(0)


func test_a_press_that_wobbles_is_still_a_press() -> void:
	var start: Vector2 = _stage.centre_of(_button)
	_stage.screen.press(0, start)
	_stage.screen.drag(0, start + Vector2(0.0, _area.drag_distance - 1.0))

	_stage.screen.release(0)

	assert_int(_presses.size()).is_equal(1)


func test_a_scroll_calls_off_the_press_under_way() -> void:
	var start: Vector2 = _stage.centre_of(_button)
	_stage.screen.press(0, start)

	_stage.screen.drag(0, start + Vector2(0.0, 12.0))
	_stage.screen.drag(0, start)
	_stage.screen.release(0)

	assert_array(_presses).is_empty()


func test_after_a_scroll_what_is_inside_is_pressed_again() -> void:
	var start: Vector2 = AT + Vector2(120.0, 100.0)
	_stage.screen.press(0, start)
	_stage.screen.drag(0, start + Vector2(0.0, 30.0))
	_stage.screen.release(0)

	_stage.tap(_button)

	assert_int(_presses.size()).is_equal(1)


func test_a_slider_inside_it_keeps_its_drag() -> void:
	var ends: Array[bool] = []
	_slider.drag_ended.connect(func(is_kept: bool) -> void: ends.append(is_kept))
	var start: Vector2 = _stage.centre_of(_slider)
	_stage.screen.press(0, start)

	_stage.screen.drag(0, start + Vector2(40.0, -30.0))
	_stage.screen.release(0)

	assert_array(ends).is_equal([true])
	assert_int(_area.scroll_vertical).is_equal(0)


func test_a_drag_that_starts_beside_it_does_not_scroll_it() -> void:
	_stage.screen.press(0, AT + FAR)

	_stage.screen.drag(0, AT + FAR - Vector2(0.0, 60.0))

	assert_int(_area.scroll_vertical).is_equal(0)


func test_what_it_scrolled_out_of_sight_is_not_pressed() -> void:
	var where: Vector2 = _stage.centre_of(_button)
	_area.scroll_vertical = 100
	await get_tree().process_frame

	_stage.screen.tap(0, where - Vector2(0.0, 100.0))

	assert_array(_presses).is_empty()
