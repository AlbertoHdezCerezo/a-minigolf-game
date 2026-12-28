extends GdUnitTestSuite
## The UI style guide: its controls are pressed and dragged through its own router, and
## its first row changes the page. ARC-21, ARC-20, ARC-15.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")

const GUIDE: PackedScene = preload("res://scenes/debug/ui_style_guide/ui_style_guide.tscn")

var _guide: Control
var _screen: FakeTouchScreen


func before_test() -> void:
	_guide = auto_free(GUIDE.instantiate())
	add_child(_guide)
	_screen = FakeTouchScreen.new(get_viewport())
	await get_tree().process_frame
	await get_tree().process_frame


func test_a_tap_on_a_toggle_turns_it_off() -> void:
	var toggle: UiButton = _guide.get_node("%Page/Sections/Buttons/ButtonToggle")

	_tap(toggle)

	assert_bool(toggle.is_on).is_false()


func test_a_tap_on_the_other_theme_gives_the_page_that_theme() -> void:
	var root: UiRoot = _guide.get_node("%Root")
	var theme_before: UiThemeConfig = root.ui_theme
	var choice: UiChoice = _guide.get_node("%Theme")

	_tap(choice.get_button(1))

	assert_object(root.ui_theme).is_not_same(theme_before)


func test_a_drag_on_a_slider_moves_it_and_does_not_scroll_the_page() -> void:
	var slider: UiSlider = _guide.get_node("%TextScale")
	var page: UiScrollArea = _guide.get_node("%Page")
	var start: Vector2 = slider.get_global_rect().get_center()
	var value: float = slider.value
	_screen.press(0, start)

	_screen.drag(0, start + Vector2(30.0, 20.0))
	_screen.release(0)

	assert_float(slider.value).is_not_equal(value)
	assert_int(page.scroll_vertical).is_equal(0)


func test_a_drag_on_the_page_scrolls_it() -> void:
	var page: UiScrollArea = _guide.get_node("%Page")
	var start: Vector2 = page.get_global_rect().get_center()
	_screen.press(0, start)

	_screen.drag(0, start - Vector2(0.0, 80.0))
	_screen.release(0)

	assert_int(page.scroll_vertical).is_greater(0)


func test_the_delete_button_opens_the_window() -> void:
	var window: UiWindow = _guide.get_node("%Window")

	_tap(_guide.get_node("%ButtonDanger") as UiButton)

	assert_bool(window.is_open()).is_true()


func test_its_tabs_are_picked_closed_and_added_as_asked() -> void:
	var tabs: UiTabStrip = _guide.get_node("%Tabs")

	tabs.picked.emit(2)
	assert_bool(tabs.get_tab(2).is_picked).is_true()
	tabs.close_requested.emit(0)
	assert_int(tabs.get_tab_count()).is_equal(3)
	assert_bool(tabs.get_tab(1).is_picked).is_true()
	tabs.new_requested.emit()

	assert_int(tabs.get_tab_count()).is_equal(4)
	assert_bool(tabs.get_tab(3).is_picked).is_true()


func _tap(control: Control) -> void:
	_screen.tap(0, control.get_global_rect().get_center())
