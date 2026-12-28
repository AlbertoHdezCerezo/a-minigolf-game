extends GdUnitTestSuite
## UiTab: one of a row of tabs. It shows a name, cut when it is long, and a dot when told;
## its cross takes presses while it is picked or under the pointer and asks to close it.
## ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const TAB: PackedScene = preload("res://lib/ui/components/ui_tab.tscn")
const AT: Vector2 = Vector2(200.0, 200.0)

var _stage: UiStage
var _tab: UiTab
var _presses: Array[bool] = []
var _closes: Array[bool] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_presses = []
	_closes = []
	_tab = TAB.instantiate()
	_tab.title = "Tower stair"
	_stage.add(_tab, AT)
	_tab.pressed.connect(func() -> void: _presses.append(true))
	_tab.close_requested.connect(func() -> void: _closes.append(true))
	await get_tree().process_frame


func test_it_shows_its_name() -> void:
	assert_str((_tab.get_node("%Title") as Label).text).is_equal("Tower stair")


func test_a_long_name_is_cut_at_its_widest() -> void:
	_tab.title = "The long way round the windmill and back again"

	var title: Label = _tab.get_node("%Title")
	assert_float(title.custom_minimum_size.x).is_equal(_tab.max_title_width)


func test_a_short_name_takes_the_room_it_needs() -> void:
	var wide: float = _tab.get_combined_minimum_size().x

	_tab.title = "Up"

	assert_float(_tab.get_combined_minimum_size().x).is_less(wide)


func test_it_has_a_dot_only_when_told() -> void:
	assert_bool((_tab.get_node("%Dot") as Control).visible).is_false()

	_tab.has_dot = true

	assert_bool((_tab.get_node("%Dot") as Control).visible).is_true()


func test_a_press_on_it_says_pressed() -> void:
	_stage.tap(_tab)

	assert_int(_presses.size()).is_equal(1)


func test_picked_a_press_on_its_cross_asks_to_close_it_and_is_not_a_press_on_it() -> void:
	_tab.is_picked = true

	_stage.tap(_tab.get_close())

	assert_int(_closes.size()).is_equal(1)
	assert_array(_presses).is_empty()


func test_at_rest_its_cross_takes_no_press_and_the_press_is_the_tabs() -> void:
	_stage.tap(_tab.get_close())

	assert_array(_closes).is_empty()
	assert_int(_presses.size()).is_equal(1)


func test_under_the_pointer_its_cross_takes_presses() -> void:
	_stage.point_at(_stage.centre_of(_tab))
	await get_tree().process_frame

	assert_bool(_tab.get_close().is_disabled).is_false()


func test_its_cross_is_named_by_the_tip_it_is_given() -> void:
	_tab.close_hint = "Close the level"

	assert_str(_tab.get_close().hint).is_equal("Close the level")
