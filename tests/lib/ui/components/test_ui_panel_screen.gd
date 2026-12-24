extends GdUnitTestSuite
## UiPanel and the screen: it says where its background shows, nowhere when it is hidden or
## not solid at all, and when that changes: it moved, came or went. ARC-21, PLAT-08.

const AT: Vector2 = Vector2(40.0, 60.0)
const CONTENT: Vector2 = Vector2(100.0, 20.0)

var _panel: UiPanel


func before_test() -> void:
	_panel = auto_free(UiPanel.new())
	_panel.position = AT
	_panel.custom_minimum_size = CONTENT
	add_child(_panel)
	await get_tree().process_frame


func test_it_shows_where_it_is() -> void:
	assert_object(_panel.get_shown_rect()).is_equal(Rect2(AT, _panel.size))


func test_hidden_it_shows_nowhere() -> void:
	_panel.hide()

	assert_bool(_panel.get_shown_rect().has_area()).is_false()


func test_not_solid_at_all_it_shows_nowhere() -> void:
	_panel.opacity = 0.0

	assert_bool(_panel.get_shown_rect().has_area()).is_false()


func test_it_says_when_it_moves() -> void:
	monitor_signals(_panel, false)

	_panel.position = AT * 2.0

	await assert_signal(_panel).is_emitted("shown_rect_changed")


func test_it_says_when_what_it_is_inside_moves() -> void:
	var parent: Control = auto_free(Control.new())
	add_child(parent)
	_panel.reparent(parent)
	await get_tree().process_frame
	monitor_signals(_panel, false)

	parent.position = AT

	await assert_signal(_panel).is_emitted("shown_rect_changed")
	assert_object(_panel.get_shown_rect().position).is_equal(AT * 2.0)


func test_it_says_when_it_leaves_the_tree_and_then_shows_nowhere() -> void:
	var said: Array[bool] = []
	_panel.shown_rect_changed.connect(func() -> void: said.append(true))

	remove_child(_panel)

	assert_array(said).is_not_empty()
	assert_bool(_panel.get_shown_rect().has_area()).is_false()
	add_child(_panel)


func test_it_says_when_it_is_back_in_the_tree() -> void:
	remove_child(_panel)
	var said: Array[bool] = []
	_panel.shown_rect_changed.connect(func() -> void: said.append(true))

	add_child(_panel)

	assert_array(said).is_not_empty()


func test_it_says_when_it_goes() -> void:
	monitor_signals(_panel, false)

	_panel.hide()

	await assert_signal(_panel).is_emitted("shown_rect_changed")


func test_it_says_when_it_is_not_solid_at_all() -> void:
	monitor_signals(_panel, false)

	_panel.opacity = 0.0

	await assert_signal(_panel).is_emitted("shown_rect_changed")
