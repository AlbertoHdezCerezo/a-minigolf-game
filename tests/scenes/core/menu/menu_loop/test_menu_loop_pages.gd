extends GdUnitTestSuite
## MenuLoop, for what the pages of its notebooks ask: the Journey's asks to go on or for a new
## journey, and the X of the settings leads back; and away the menu has no level pictures in
## memory. FRONT-02, FRONT-03, ARC-31, ARC-35.

const MENU: PackedScene = preload("res://scenes/core/menu/menu_loop/menu_loop.tscn")
const FRAME: float = 1.0 / 60.0
## Nothing is saved in it.
const FOLDER: String = "user://test_menu_loop_pages"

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


func test_away_the_menu_has_no_level_pictures_until_it_is_shown_again() -> void:
	var level_picture_library: LevelPictureLibrary = auto_free(LevelPictureLibrary.new())
	level_picture_library.store = LevelPictureStore.new(
		create_temp_dir("shipped"), create_temp_dir("saved")
	)
	add_child(level_picture_library)
	var progress := Progress.new(FOLDER)
	_menu.is_motion_reduced = false
	_menu.set_up(Journey.new(progress), SingleHole.new(progress), level_picture_library)
	_run(1.0)
	assert_int(_count_level_pictures()).is_greater(1)

	_menu.show_page(NotebookStack.AWAY)
	_run(7.0)
	assert_int(_count_level_pictures()).is_equal(0)

	_menu.show_page(NotebookStack.LANDING)
	_run(1.0)
	assert_int(_count_level_pictures()).is_greater(1)


## Moves the menu, with the time in the hands of the test.
func _run(seconds: float) -> void:
	var players: Array[AnimationPlayer] = [_menu.get_node(^"%Opening"), _menu.get_node(^"%Leaving")]
	_stack.set_process(false)
	for frame: int in roundi(seconds / FRAME):
		for player: AnimationPlayer in players:
			player.advance(FRAME)
		_stack._process(FRAME)
		_menu._process(FRAME)


## How many photos have a level picture, on all its pages.
func _count_level_pictures() -> int:
	var photos: Array[Node] = _stack.find_children("Photo", "PaperSheet", true, false)
	return photos.filter(func(photo: PaperSheet) -> bool: return photo.picture != null).size()
