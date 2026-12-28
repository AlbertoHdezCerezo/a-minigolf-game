extends GdUnitTestSuite
## LevelEditorTabs: the levels open in the editor, each in a tab over the HUD. It shows
## the HUD the level of the tab shown, never opens a file twice, shows another level when
## the one shown is closed, and only asks for a new level and for closing one, after a
## question when the level has changes not saved. ARC-21, ARC-20.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const TABS: PackedScene = preload("res://scenes/core/level_editor_tabs/level_editor_tabs.tscn")

var _tabs: LevelEditorTabs
var _strip: UiTabStrip
var _screen: FakeTouchScreen
var _first: LevelEditorTabData
var _second: LevelEditorTabData
var _shown: Array[LevelEditorTabData] = []
var _asked_to_close: Array[LevelEditorTabData] = []
var _saved_first: Array[bool] = []
var _asked_for_new: Array[bool] = []


func before_test() -> void:
	_shown = []
	_asked_to_close = []
	_saved_first = []
	_asked_for_new = []
	_tabs = auto_free(TABS.instantiate())
	add_child(_tabs)
	_strip = _tabs.get_node("%Strip")
	_screen = FakeTouchScreen.new(get_viewport())
	_first = _make("First tiles", "first_tiles.json")
	_second = _make("Tower stair", "tower_stair.json")
	_second.is_saved = false
	_tabs.open(_first)
	_tabs.open(_second)
	_tabs.shown_changed.connect(func() -> void: _shown.append(_tabs.get_shown()))
	_tabs.close_requested.connect(
		func(tab: LevelEditorTabData, is_saved_first: bool) -> void:
			_asked_to_close.append(tab)
			_saved_first.append(is_saved_first)
	)
	_tabs.new_requested.connect(func() -> void: _asked_for_new.append(true))
	# The strip gives the tabs their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func test_a_level_that_is_opened_is_shown_on_its_tab_and_on_the_hud() -> void:
	assert_object(_tabs.get_shown()).is_same(_second)
	assert_str(_strip.get_tab(1).title).is_equal("Tower stair")
	assert_bool(_strip.get_tab(1).is_picked).is_true()
	assert_str(_tabs.get_hud().get_level_name().level_name).is_equal("Tower stair")
	assert_str(_tabs.get_hud().file_name).is_equal("tower_stair.json")
	assert_bool(_tabs.get_hud().is_saved).is_false()


func test_a_level_not_saved_has_a_dot_and_a_tip_that_says_so() -> void:
	assert_bool(_strip.get_tab(1).has_dot).is_true()
	assert_str(_strip.get_tab(1).hint).is_equal(LevelEditorHud.NOT_SAVED)
	assert_bool(_strip.get_tab(0).has_dot).is_false()
	assert_str(_strip.get_tab(0).hint).is_equal("first_tiles.json")


func test_a_file_already_open_is_shown_and_not_opened_twice() -> void:
	_tabs.open(_make("First tiles", "first_tiles.json"))

	assert_int(_strip.get_tab_count()).is_equal(2)
	assert_object(_tabs.get_shown()).is_same(_first)
	assert_array(_shown).is_equal([_first])


func test_levels_never_saved_show_as_untitled_each_in_its_tab() -> void:
	_tabs.open(_make("", ""))
	_tabs.open(_make("", ""))

	assert_int(_strip.get_tab_count()).is_equal(4)
	assert_str(_strip.get_tab(3).title).is_equal(LevelEditorTabs.UNTITLED)


func test_a_press_on_a_tab_shows_its_level() -> void:
	_tap(_strip.get_tab(0))

	assert_object(_tabs.get_shown()).is_same(_first)
	assert_array(_shown).is_equal([_first])
	assert_str(_tabs.get_hud().get_level_name().level_name).is_equal("First tiles")
	assert_bool(_tabs.get_hud().is_saved).is_true()


func test_a_press_on_the_cross_of_a_saved_level_asks_to_close_it_and_closes_nothing() -> void:
	_tap(_strip.get_tab(0))

	_tap(_strip.get_tab(0).get_close())

	assert_array(_asked_to_close).is_equal([_first])
	assert_array(_saved_first).is_equal([false])
	assert_bool(_question().is_open()).is_false()
	assert_int(_strip.get_tab_count()).is_equal(2)


func test_closing_a_level_not_saved_shows_it_and_a_question_first() -> void:
	_tap(_strip.get_tab(0))
	_strip.close_requested.emit(1)

	assert_bool(_question().is_open()).is_true()
	assert_object(_tabs.get_shown()).is_same(_second)
	assert_str((_tabs.get_node("%Words") as Label).text).contains("Tower stair")
	assert_array(_asked_to_close).is_empty()


func test_answered_save_it_asks_to_close_the_level_after_saving_it() -> void:
	_strip.close_requested.emit(1)

	(_tabs.get_node("%Save") as UiButton).pressed.emit()

	assert_array(_asked_to_close).is_equal([_second])
	assert_array(_saved_first).is_equal([true])
	assert_bool(_question().is_open()).is_false()


func test_answered_discard_it_asks_to_close_the_level_as_it_is() -> void:
	_strip.close_requested.emit(1)

	(_tabs.get_node("%Discard") as UiButton).pressed.emit()

	assert_array(_asked_to_close).is_equal([_second])
	assert_array(_saved_first).is_equal([false])
	assert_bool(_question().is_open()).is_false()


func test_answered_cancel_it_asks_nothing() -> void:
	_strip.close_requested.emit(1)

	(_tabs.get_node("%Cancel") as UiButton).pressed.emit()

	assert_array(_asked_to_close).is_empty()
	assert_bool(_question().is_open()).is_false()
	assert_int(_strip.get_tab_count()).is_equal(2)


func test_the_question_goes_when_its_level_is_closed() -> void:
	_strip.close_requested.emit(1)

	_tabs.close(_second)

	assert_bool(_question().is_open()).is_false()


func test_a_press_on_the_button_asks_for_a_new_level() -> void:
	_tap(_strip.get_node("%New") as Control)

	assert_int(_asked_for_new.size()).is_equal(1)
	assert_int(_strip.get_tab_count()).is_equal(2)


func test_closing_the_level_shown_shows_the_one_in_its_place() -> void:
	var third: LevelEditorTabData = _make("Windmill", "windmill.json")
	_tabs.open(third)
	_tabs.open(_second)
	_shown.clear()

	_tabs.close(_second)

	assert_object(_tabs.get_shown()).is_same(third)
	assert_array(_shown).is_equal([third])


func test_closing_the_last_tab_while_shown_shows_the_one_before() -> void:
	_tabs.close(_second)

	assert_object(_tabs.get_shown()).is_same(_first)


func test_closing_another_level_keeps_the_one_shown() -> void:
	_tabs.close(_first)

	assert_object(_tabs.get_shown()).is_same(_second)
	assert_array(_shown).is_empty()
	assert_int(_strip.get_tab_count()).is_equal(1)
	assert_bool(_strip.get_tab(0).is_picked).is_true()


func test_closing_the_only_level_shows_none() -> void:
	_tabs.close(_first)

	_tabs.close(_second)

	assert_object(_tabs.get_shown()).is_null()
	assert_array(_shown).is_equal([null])
	assert_str(_tabs.get_hud().get_level_name().level_name).is_equal("")


func test_changes_to_a_level_show_when_it_is_told() -> void:
	_second.level.name = "Tower stairs"
	_second.is_saved = true

	_tabs.show_changes()

	assert_str(_strip.get_tab(1).title).is_equal("Tower stairs")
	assert_bool(_strip.get_tab(1).has_dot).is_false()
	assert_bool(_tabs.get_hud().is_saved).is_true()


func test_the_hud_sits_under_the_strip() -> void:
	var play: Control = _tabs.get_hud().get_node("%Play")

	assert_float(play.get_global_rect().position.y).is_greater(_strip.get_global_rect().end.y)


func test_the_strip_and_the_hud_take_the_inks_of_the_sky_it_is_given() -> void:
	var bar: UiRoot = _tabs.get_node("%Bar")
	var dark: Theme = bar.theme

	_tabs.background = Color.WHITE

	assert_object(bar.theme).is_not_same(dark)
	assert_object(_tabs.get_hud().background).is_equal(Color.WHITE)


func _question() -> UiWindow:
	return _tabs.get_node("%Question")


func _make(level_name: String, file_name: String) -> LevelEditorTabData:
	var tab := LevelEditorTabData.new()
	tab.level.name = level_name
	tab.file_name = file_name
	return tab


func _tap(control: Control) -> void:
	_screen.tap(0, control.get_global_rect().get_center())
