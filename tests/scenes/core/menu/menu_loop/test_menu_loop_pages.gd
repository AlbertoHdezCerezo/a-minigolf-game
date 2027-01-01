extends GdUnitTestSuite
## MenuLoop, for what the pages of its notebooks ask: the Journey's asks to go on or for a new
## journey, and the X of the settings leads back; away the menu has no level pictures in memory; and
## the landing page comes back whole, however the device changes meanwhile.
## FRONT-02, FRONT-03, PLAT-11, ARC-31, ARC-35.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const MENU: PackedScene = preload("res://scenes/core/menu/menu_loop/menu_loop.tscn")
const FRAME: float = 1.0 / 60.0
## Nothing is saved in it.
const FOLDER: String = "user://test_menu_loop_pages"
## Longer than the page takes to leave or to come back.
const SETTLED: float = 3.0

var _device: PretendDevice
var _menu: MenuLoop
var _stack: NotebookStack


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_menu = auto_free(MENU.instantiate())
	_device.is_motion_reduced = true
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


func test_the_landing_page_comes_back_whole_when_the_device_changes_while_it_is_away(
	is_reduced_to_leave: bool, _test_parameters := [[false], [true]]
) -> void:
	var title: LandingTitle = _menu.get_node(^"%LandingTitle")
	var texts: Control = title.get_parent()
	var leaving: AnimationPlayer = _menu.get_node(^"%Leaving")
	_device.is_motion_reduced = is_reduced_to_leave
	_menu.show_page(NotebookStack.AWAY)
	leaving.advance(SETTLED)
	assert_float(texts.modulate.a).is_equal_approx(0.0, 0.001)

	_device.is_motion_reduced = not is_reduced_to_leave
	_menu.show_page(NotebookStack.LANDING)
	leaving.advance(SETTLED)

	assert_float(texts.modulate.a).is_equal_approx(1.0, 0.001)
	assert_float(title.offset_transform_position.y).is_equal_approx(0.0, 0.01)


func test_away_the_menu_has_no_level_pictures_until_it_is_shown_again() -> void:
	var level_picture_library: LevelPictureLibrary = auto_free(LevelPictureLibrary.new())
	level_picture_library.store = LevelPictureStore.new(
		create_temp_dir("shipped"), create_temp_dir("saved")
	)
	add_child(level_picture_library)
	var progress := Progress.new(FOLDER)
	_device.is_motion_reduced = false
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
