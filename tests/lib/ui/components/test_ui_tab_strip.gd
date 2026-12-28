extends GdUnitTestSuite
## UiTabStrip: a row of tabs after a button for a new one. It shows the tabs it is told,
## asks for what the person does, and where there is no room scrolls them, with a tab
## newly picked brought into view. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const STRIP: PackedScene = preload("res://lib/ui/components/ui_tab_strip.tscn")
const AT: Vector2 = Vector2(40.0, 100.0)
const WIDTH: float = 700.0
const TITLES: PackedStringArray = ["First tiles", "Tower stair", "Windmill"]

var _stage: UiStage
var _strip: UiTabStrip
var _picks: Array[int] = []
var _closes: Array[int] = []
var _news: Array[bool] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_picks = []
	_closes = []
	_news = []
	_strip = STRIP.instantiate()
	_stage.add(_strip, AT)
	_strip.picked.connect(func(index: int) -> void: _picks.append(index))
	_strip.close_requested.connect(func(index: int) -> void: _closes.append(index))
	_strip.new_requested.connect(func() -> void: _news.append(true))
	await _show(TITLES, 0)


func test_it_shows_a_tab_for_each_name_with_one_picked() -> void:
	assert_int(_strip.get_tab_count()).is_equal(3)
	assert_str(_strip.get_tab(1).title).is_equal("Tower stair")
	assert_bool(_strip.get_tab(0).is_picked).is_true()
	assert_bool(_strip.get_tab(1).is_picked).is_false()


func test_told_fewer_names_it_shows_fewer_tabs() -> void:
	await _show(["Windmill"], 0)

	assert_int(_strip.get_tab_count()).is_equal(1)
	assert_str(_strip.get_tab(0).title).is_equal("Windmill")


func test_it_puts_a_dot_and_a_tip_on_the_tabs_it_is_told() -> void:
	_strip.show_tabs(TITLES, 0, [1], ["a.json", "Not saved", "c.json"])

	assert_bool(_strip.get_tab(1).has_dot).is_true()
	assert_bool(_strip.get_tab(2).has_dot).is_false()
	assert_str(_strip.get_tab(1).hint).is_equal("Not saved")


func test_a_press_on_another_tab_says_it_was_picked() -> void:
	_stage.tap(_strip.get_tab(2))

	assert_array(_picks).is_equal([2])


func test_a_press_on_the_picked_tab_says_nothing() -> void:
	_stage.tap(_strip.get_tab(0))

	assert_array(_picks).is_empty()


func test_a_press_on_the_cross_of_the_picked_tab_asks_to_close_it() -> void:
	_stage.tap(_strip.get_tab(0).get_close())

	assert_array(_closes).is_equal([0])
	assert_int(_strip.get_tab_count()).is_equal(3)


func test_a_press_on_its_button_asks_for_a_new_tab() -> void:
	_stage.tap(_strip.get_node("%New") as Control)

	assert_int(_news.size()).is_equal(1)


func test_its_button_comes_before_the_first_tab() -> void:
	var button: Control = _strip.get_node("%New")
	var first: Rect2 = _strip.get_tab(0).get_global_rect()

	assert_float(button.get_global_rect().position.x).is_equal(AT.x)
	assert_float(first.position.x).is_equal_approx(button.get_global_rect().end.x + _strip.gap, 1.0)


func test_a_drag_along_tabs_with_no_room_scrolls_them_and_picks_none() -> void:
	_strip.size.x = 200.0
	await get_tree().process_frame
	var scroll: UiScrollArea = _strip.get_node("%Scroll")
	var start: Vector2 = scroll.get_global_rect().get_center()

	_stage.screen.press(0, start)
	_stage.screen.drag(0, start - Vector2(60.0, 0.0))
	_stage.screen.release(0)

	assert_int(scroll.scroll_horizontal).is_greater(0)
	assert_array(_picks).is_empty()


func test_told_the_same_pick_again_it_stays_where_it_was_scrolled() -> void:
	_strip.size.x = 200.0
	await _show(TITLES, 2)
	var scroll: UiScrollArea = _strip.get_node("%Scroll")
	scroll.scroll_horizontal = 0

	await _show(["First tiles", "Tower stairs", "Windmill"], 2)

	assert_int(scroll.scroll_horizontal).is_equal(0)


func test_with_no_room_for_every_tab_the_picked_one_is_brought_into_view() -> void:
	_strip.size.x = 200.0
	await get_tree().process_frame

	await _show(TITLES, 2)

	var scroll: UiScrollArea = _strip.get_node("%Scroll")
	assert_bool(scroll.get_global_rect().encloses(_strip.get_tab(2).get_global_rect())).is_true()


func _show(titles: PackedStringArray, picked: int) -> void:
	_strip.show_tabs(titles, picked)
	_strip.size = Vector2(minf(_strip.size.x, WIDTH) if _strip.size.x > 0.0 else WIDTH, 0.0)
	# The tabs get their places on the next frame, and the picked one is shown after.
	await get_tree().process_frame
	await get_tree().process_frame
