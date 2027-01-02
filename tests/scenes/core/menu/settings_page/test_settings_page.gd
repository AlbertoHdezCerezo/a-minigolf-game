extends GdUnitTestSuite
## SettingsPage, in its notebook and under a finger: it shows what the player chose; a tap fills a
## bar up to a place or peels its last sticker; a slide sticks and peels as it goes; each bar
## changes its own sound and no other; what is chosen is kept; and a closed page takes no finger.
## FRONT-09, SND-05, SAVE-04.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/menu/notebook_stack/notebook_stack.tscn")
const FOLDER: String = "user://test_settings_page"
const FRAME: float = 1.0 / 60.0
## Longer than any change takes.
const SETTLED: float = 6.0
const EFFECTS: PlayerSettings.Sound = PlayerSettings.Sound.EFFECTS
const NATURE: PlayerSettings.Sound = PlayerSettings.Sound.NATURE
const MUSIC: PlayerSettings.Sound = PlayerSettings.Sound.MUSIC
const BARS: Dictionary[PlayerSettings.Sound, NodePath] = {
	EFFECTS: ^"%Effects", NATURE: ^"%Nature", MUSIC: ^"%Music"
}
## Past the left end of a bar, from its middle.
const PAST_THE_LEFT: float = -178.0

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


func test_it_shows_what_the_player_chose_each_time_it_opens() -> void:
	Settings.saved.set_volume(MUSIC, 2)
	_open()
	assert_int(_stuck_on(MUSIC)).is_equal(2)
	assert_int(_stuck_on(NATURE)).is_equal(PlayerSettings.FULL_VOLUME)

	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)
	Settings.saved.set_volume(MUSIC, 4)
	_open()

	assert_int(_stuck_on(MUSIC)).is_equal(4)


func test_a_bar_has_a_place_for_every_step_of_a_volume() -> void:
	for sound: PlayerSettings.Sound in BARS:
		assert_int(_places(sound).size()).is_equal(PlayerSettings.FULL_VOLUME)


func test_a_tap_fills_the_bar_up_to_a_place() -> void:
	Settings.saved.set_volume(NATURE, 1)
	_open()

	_tap(NATURE, 4)

	assert_int(Settings.saved.get_volume(NATURE)).is_equal(4)
	assert_int(_stuck_on(NATURE)).is_equal(4)


func test_a_tap_on_a_sticker_before_the_last_leaves_it_as_the_last() -> void:
	_open()

	_tap(NATURE, 2)

	assert_int(Settings.saved.get_volume(NATURE)).is_equal(2)
	assert_int(_stuck_on(NATURE)).is_equal(2)


func test_a_tap_on_the_last_sticker_peels_it_also_the_only_one() -> void:
	Settings.saved.set_volume(MUSIC, 2)
	_open()

	_tap(MUSIC, 2)
	assert_int(Settings.saved.get_volume(MUSIC)).is_equal(1)

	_tap(MUSIC, 1)
	assert_int(Settings.saved.get_volume(MUSIC)).is_equal(0)
	assert_int(_stuck_on(MUSIC)).is_equal(0)


func test_a_slide_sticks_and_peels_as_it_goes() -> void:
	Settings.saved.set_volume(EFFECTS, 0)
	_open()

	_screen.press(0, _on_place(EFFECTS, 1))
	_screen.drag(0, _on_place(EFFECTS, 4))
	assert_int(Settings.saved.get_volume(EFFECTS)).is_equal(4)
	_screen.drag(0, _on_place(EFFECTS, 2))
	assert_int(Settings.saved.get_volume(EFFECTS)).is_equal(2)
	_screen.drag(0, _at(EFFECTS, PAST_THE_LEFT))
	_screen.release(0)

	assert_int(Settings.saved.get_volume(EFFECTS)).is_equal(0)


func test_each_bar_changes_its_own_sound_and_says_what_it_was() -> void:
	for sound: PlayerSettings.Sound in BARS:
		Settings.saved.set_volume(sound, PlayerSettings.FULL_VOLUME)
	_open()
	var picked: Array[Array] = []
	_page.volume_picked.connect(
		func(sound: PlayerSettings.Sound, volume: int, before: int) -> void:
			picked.append([sound, volume, before])
	)

	_tap(EFFECTS, 1)
	_tap(NATURE, 2)
	_tap(MUSIC, 3)

	assert_array(picked).contains_exactly([[EFFECTS, 1, 5], [NATURE, 2, 5], [MUSIC, 3, 5]])


func test_what_was_chosen_is_there_the_next_time() -> void:
	_open()

	_tap(MUSIC, 1)

	assert_int(PretendSettings.read(FOLDER).get_volume(MUSIC)).is_equal(1)


func test_a_finger_that_leaves_the_bar_before_it_lifts_changes_nothing() -> void:
	_open()

	_screen.press(0, _on_place(MUSIC, 2))
	_screen.drag(0, _on_place(MUSIC, 2) + Vector2(0.0, 200.0))
	_screen.release(0)
	_run(SETTLED)

	assert_int(Settings.saved.get_volume(MUSIC)).is_equal(PlayerSettings.FULL_VOLUME)
	assert_str(_stack.page).is_equal(NotebookStack.SETTINGS)


func test_a_second_finger_calls_off_a_tap() -> void:
	_open()

	_screen.press(0, _on_place(MUSIC, 2))
	_screen.press(1, _on_place(NATURE, 2))
	_screen.release(1)
	_screen.release(0)

	assert_int(Settings.saved.get_volume(MUSIC)).is_equal(PlayerSettings.FULL_VOLUME)
	assert_int(Settings.saved.get_volume(NATURE)).is_equal(PlayerSettings.FULL_VOLUME)


func test_a_slide_the_system_takes_away_keeps_what_it_chose() -> void:
	_open()

	_screen.press(0, _on_place(MUSIC, 5))
	_screen.drag(0, _on_place(MUSIC, 2))
	_screen.cancel(0)
	_run(SETTLED)

	assert_int(Settings.saved.get_volume(MUSIC)).is_equal(2)
	assert_int(_stuck_on(MUSIC)).is_equal(2)


func test_a_closed_page_takes_no_finger() -> void:
	_tap(MUSIC, 1)

	assert_int(Settings.saved.get_volume(MUSIC)).is_equal(PlayerSettings.FULL_VOLUME)


func test_with_reduced_motion_the_stickers_do_not_move() -> void:
	_open()
	_device.is_motion_reduced = true

	_screen.tap(0, _on_place(MUSIC, 1))

	assert_bool(_page.is_moving()).is_false()
	assert_int(_stuck_on(MUSIC)).is_equal(1)


func test_stickers_move_one_after_another() -> void:
	_open()

	_screen.tap(0, _on_place(MUSIC, 1))

	assert_bool(_page.is_moving()).is_true()
	_run(SETTLED)
	assert_bool(_page.is_moving()).is_false()
	assert_int(_stuck_on(MUSIC)).is_equal(1)


func _open() -> void:
	_stack.show_page(NotebookStack.SETTINGS)
	_run(SETTLED)


## Taps the [param place] of the bar of [param sound], counted from 1.
func _tap(sound: PlayerSettings.Sound, place: int) -> void:
	_screen.tap(0, _on_place(sound, place))
	_run(SETTLED)


func _on_place(sound: PlayerSettings.Sound, place: int) -> Vector2:
	return _at(sound, _places(sound)[place - 1].position.x)


## Returns where on the screen the bar of [param sound] is, [param along] from its middle.
func _at(sound: PlayerSettings.Sound, along: float) -> Vector2:
	var bar: StickerBar = _page.get_node(BARS[sound])
	var stage := _stack.get_viewport() as PaperStage
	var on_stage: Vector2 = stage.get_camera_3d().unproject_position(
		bar.to_global(Vector3(along, 0.0, 0.0))
	)
	return on_stage * get_viewport().get_visible_rect().size / Vector2(stage.size)


func _places(sound: PlayerSettings.Sound) -> Array[StickerPlace]:
	var places: Array[StickerPlace] = []
	places.assign(_page.get_node(BARS[sound]).find_children("*", "StickerPlace", false))
	return places


## Returns how many stickers of the bar of [param sound] can be seen.
func _stuck_on(sound: PlayerSettings.Sound) -> int:
	var stuck: int = 0
	for place: StickerPlace in _places(sound):
		if (place.get_node(^"%Sticker") as Node3D).visible:
			stuck += 1
	return stuck


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stack._process(FRAME)
