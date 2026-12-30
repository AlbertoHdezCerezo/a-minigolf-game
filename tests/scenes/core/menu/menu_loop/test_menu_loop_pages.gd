extends GdUnitTestSuite
## MenuLoop, for what the pages of its notebooks ask: the Journey's asks to go on or for a new
## journey, and the X of the settings leads back. FRONT-02, FRONT-03, ARC-31.

const MENU: PackedScene = preload("res://scenes/core/menu/menu_loop/menu_loop.tscn")

var _menu: MenuLoop
var _stack: NotebookStack


func before_test() -> void:
	_menu = auto_free(MENU.instantiate())
	_menu.is_motion_reduced = true
	add_child(_menu)
	_stack = _menu.get_node(^"%NotebookStack")
	_menu.start()


func test_the_x_of_the_settings_leads_back() -> void:
	_menu.show_page(NotebookStack.SETTINGS)

	_stack.get_page(NotebookStack.SETTINGS).close_sticker.pressed.emit()

	assert_str(_stack.page).is_equal(NotebookStack.LANDING)


func test_the_page_of_the_journey_asks_for_it_or_for_a_new_one() -> void:
	var asked: Array[String] = []
	_menu.journey_requested.connect(func() -> void: asked.append("go on"))
	_menu.new_journey_requested.connect(func() -> void: asked.append("new"))
	var page: JourneyPage = _stack.get_page(NotebookStack.JOURNEY)

	page.play_pressed.emit()
	page.journey_reset_confirmed.emit()

	assert_array(asked).is_equal(["go on", "new"])
