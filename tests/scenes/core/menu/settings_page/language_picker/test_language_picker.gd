extends GdUnitTestSuite
## LanguagePicker, on the page of the settings and under a finger: every language has a place, and
## the one in use its sticker; a tap on another sticks that one, peels the one before and is kept;
## a finger that leaves its place picks nothing; and a closed page takes no finger.
## FRONT-09, PLAT-12, SAVE-04.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/menu/notebook_stack/notebook_stack.tscn")
const FOLDER: String = "user://test_language_picker"
const FRAME: float = 1.0 / 60.0
## Longer than any change takes.
const SETTLED: float = 6.0

var _device: PretendDevice
var _stack: NotebookStack
var _page: SettingsPage
var _screen: FakeTouchScreen


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	PretendSettings.put_in_place(self, FOLDER)
	var router: DragInputRouter = auto_free(DragInputRouter.new())
	router.config = InputConfig.new()
	add_child(router)
	var stage: PaperStage = auto_free(STAGE.instantiate())
	_stack = STACK.instantiate()
	_stack.picture = auto_free(ColorRect.new())
	add_child(_stack.picture)
	stage.add_child(_stack)
	add_child(stage)
	Draggable.connect_all_in(stage, router)
	# The tests move the time themselves.
	_stack.set_process(false)
	_page = _stack.get_page(NotebookStack.SETTINGS)
	_screen = FakeTouchScreen.new(get_viewport())


func test_every_language_has_one_place() -> void:
	var languages: Array[StringName] = []
	for place: LanguagePlace in _places():
		languages.append(place.language)

	assert_array(languages).contains_exactly(PlayerSettings.LANGUAGES)


func test_the_language_in_use_has_its_sticker() -> void:
	_device.spoken = &"it"
	_open()
	assert_array(_stuck()).contains_exactly([&"it"])

	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)
	Settings.saved.language = &"pt"
	_open()

	assert_array(_stuck()).contains_exactly([&"pt"])


func test_a_tap_on_each_sticks_it_peels_the_one_before_and_is_kept() -> void:
	_open()

	for language: StringName in [&"es", &"de", &"fr", &"it", &"pt", &"en"]:
		_screen.tap(0, _on(language))
		_run(SETTLED)

		assert_array(_stuck()).contains_exactly([language])
		assert_str(PretendSettings.read(FOLDER).language).is_equal(language)


func test_a_tap_on_the_one_in_use_changes_nothing() -> void:
	_open()
	var picks: Array[bool] = _listen()

	_screen.tap(0, _on(&"en"))
	_run(SETTLED)

	assert_array(picks).is_empty()
	assert_array(_stuck()).contains_exactly([&"en"])


func test_the_game_already_speaks_it_when_the_page_says_so() -> void:
	_open()
	var spoken: Array[StringName] = []
	_page.language_picked.connect(func() -> void: spoken.append(Settings.language()))

	_screen.tap(0, _on(&"fr"))

	assert_array(spoken).contains_exactly([&"fr"])


func test_a_finger_that_leaves_its_place_picks_neither() -> void:
	_open()
	var picks: Array[bool] = _listen()

	_screen.press(0, _on(&"es"))
	_screen.drag(0, _on(&"fr"))
	_screen.release(0)

	assert_array(picks).is_empty()


func test_a_closed_page_takes_no_finger() -> void:
	var picks: Array[bool] = _listen()

	_screen.tap(0, _on(&"es"))

	assert_array(picks).is_empty()


func test_the_stickers_move_unless_motion_is_reduced() -> void:
	_open()
	_screen.tap(0, _on(&"es"))
	assert_bool(_page.is_moving()).is_true()
	_run(SETTLED)

	_device.is_motion_reduced = true
	_screen.tap(0, _on(&"de"))

	assert_bool(_page.is_moving()).is_false()
	assert_array(_stuck()).contains_exactly([&"de"])


func _open() -> void:
	_stack.show_page(NotebookStack.SETTINGS)
	_run(SETTLED)


## Returns a list that gets longer each time the player picks a language.
func _listen() -> Array[bool]:
	var picks: Array[bool] = []
	_page.language_picked.connect(func() -> void: picks.append(true))
	return picks


func _places() -> Array[LanguagePlace]:
	var places: Array[LanguagePlace] = []
	places.assign(_page.get_node(^"%Languages").find_children("*", "LanguagePlace", false))
	return places


## Returns the languages whose sticker can be seen.
func _stuck() -> Array[StringName]:
	var stuck: Array[StringName] = []
	for place: LanguagePlace in _places():
		if (place.get_node(^"%Sticker") as Node3D).visible:
			stuck.append(place.language)
	return stuck


## Returns where on the screen the place of [param language] is.
func _on(language: StringName) -> Vector2:
	for place: LanguagePlace in _places():
		if place.language == language:
			return PaperStage.shown_at(place, Vector3.ZERO)
	return Vector2.INF


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stack._process(FRAME)
