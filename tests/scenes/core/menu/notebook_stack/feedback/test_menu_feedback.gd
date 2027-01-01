extends GdUnitTestSuite
## MenuFeedback and the NotebookFeedback of each notebook in their NotebookStack, moved by the
## tests: what is heard as the pages change, the strip rolls, a sticker is pressed and a sound gets
## another volume. FRONT-08, FRONT-09, ARC-18.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const MadeLevels := preload("res://tests/utils/scripts/made_levels.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/menu/notebook_stack/notebook_stack.tscn")
const FOLDER: String = "user://test_menu_feedback"
const FRAME: float = 1.0 / 60.0
## Longer than any change takes.
const SETTLED: float = 6.0
## Right of the middle of the screen and up from its foot.
const PHOTO: Vector2 = Vector2(125.0, 374.0)

var _device: PretendDevice
var _stack: NotebookStack
var _screen: FakeTouchScreen
var _feedbacks: Array[Feedback] = []
## How many times each sound was heard to start.
var _heard: Dictionary[StringName, int] = {}
## The followed sounds that are heard now.
var _going_on: Array[ContactSoundPlayer] = []


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_heard = {}
	_going_on = []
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
	_feedbacks.assign(_stack.find_children("*", "Feedback", true, false))
	for feedback: Feedback in _feedbacks:
		feedback.process_mode = Node.PROCESS_MODE_DISABLED
	_screen = FakeTouchScreen.new(get_viewport())


func after_test() -> void:
	SavedFolder.remove(FOLDER)


func test_put_on_a_page_nothing_is_heard() -> void:
	_stack.put_on(NotebookStack.SINGLE_HOLE)
	_run(SETTLED)

	assert_dict(_heard).is_empty()


func test_let_in_each_notebook_is_heard_once() -> void:
	_stack.wait_below()
	_stack.let_in()
	_run(SETTLED)

	assert_dict(_heard).is_equal({&"Slides": 3})


func test_from_one_notebook_to_another_the_first_closes_and_the_second_opens() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)
	var at_first: Dictionary[StringName, int] = _heard.duplicate()
	_stack.show_page(NotebookStack.SETTINGS)
	_run(SETTLED)

	assert_dict(at_first).is_equal({&"Opens": 1})
	assert_dict(_heard).is_equal({&"Opens": 2, &"Lands": 1})


func test_opened_again_while_its_cover_falls_it_lands_and_opens() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)
	_heard.clear()

	_stack.show_page(NotebookStack.LANDING)
	_run(0.5)
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	assert_dict(_heard).is_equal({&"Lands": 1, &"Opens": 1})


func test_back_from_a_level_the_notebooks_are_heard_coming_in() -> void:
	_stack.show_page(NotebookStack.AWAY)
	_run(SETTLED)
	var leaving: Array[StringName] = _heard.keys()
	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	assert_array(leaving).is_empty()
	assert_int(_heard.get(&"Slides", 0)).is_equal(3)


func test_an_open_notebook_leaves_for_a_level_in_silence() -> void:
	_open_single_hole()

	_stack.show_page(NotebookStack.AWAY)
	_run(SETTLED)

	assert_dict(_heard).is_empty()


func test_back_from_a_level_to_its_page_only_its_notebook_is_heard() -> void:
	_open_single_hole()
	_stack.show_page(NotebookStack.AWAY)
	_run(SETTLED)

	_stack.show_page(NotebookStack.SINGLE_HOLE)
	_run(_stack.config.after_pause + 0.5)
	var at_first: Array[StringName] = _heard.keys()
	_run(SETTLED)

	assert_array(at_first).contains_exactly([&"Slides"])
	assert_dict(_heard).is_equal({&"Slides": 1, &"Opens": 1})


func test_opened_again_before_its_cover_closes_nothing_is_heard() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)
	_heard.clear()

	_stack.show_page(NotebookStack.LANDING)
	_run(0.05)
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	assert_dict(_heard).is_empty()


func test_with_reduced_motion_the_page_rustles_and_no_cover_is_heard() -> void:
	_device.is_motion_reduced = true
	_stack.wait_below()
	_stack.let_in()
	_run(2.0)
	_stack.show_page(NotebookStack.JOURNEY)
	_run(1.0)

	assert_dict(_heard).is_equal({&"Rustles": 1})


func test_with_reduced_motion_it_leaves_for_a_level_in_silence() -> void:
	_device.is_motion_reduced = true
	_stack.show_page(NotebookStack.AWAY)
	_run(1.0)

	assert_dict(_heard).is_empty()


func test_a_flicked_strip_is_heard_photo_by_photo_and_once_as_it_settles() -> void:
	_open_single_hole()
	_screen.press(0, _on(PHOTO))
	_screen.drag(0, _on(PHOTO + Vector2(0.0, 160.0)))
	_screen.release(0)
	_run(SETTLED)

	assert_int(_heard.get(&"PhotoPasses", 0)).is_greater(0)
	assert_int(_heard.get(&"Rustles", 0)).is_equal(1)


func test_a_pressed_sticker_is_heard_and_heard_again_as_it_peels() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)
	_heard.clear()
	var sticker: PaperSticker = _stack.get_page(NotebookStack.JOURNEY).close_sticker

	sticker.stuck_down.emit()
	_run(FRAME)
	var pressed: Array[StringName] = _heard.keys()
	sticker.peeled.emit()
	_run(FRAME)

	assert_array(pressed).contains_exactly([&"Sticks"])
	assert_array(_heard.keys()).contains([&"Peels"])


func test_the_sound_effects_are_tried_out_with_a_knock_of_the_ball() -> void:
	_menu_feedback().try_out(PlayerSettings.Sound.EFFECTS, 3, 2)
	_run(FRAME)

	assert_dict(_heard).is_equal({&"Sticks": 1, &"Knocks": 1})
	assert_array(_ringing()).is_empty()


func test_the_music_is_tried_out_with_a_note_among_the_music() -> void:
	# A note is no sound the test moves by itself.
	_menu_feedback().process_mode = Node.PROCESS_MODE_ALWAYS
	_menu_feedback().try_out(PlayerSettings.Sound.MUSIC, 2, 3)
	_run(FRAME)

	assert_dict(_heard).is_equal({&"Peels": 1})
	assert_array(_ringing()).has_size(1)
	assert_str(_ringing()[0].bus).is_equal(MusicLayerPlayer.BUS)


func test_music_turned_off_plays_no_note() -> void:
	_menu_feedback().process_mode = Node.PROCESS_MODE_ALWAYS
	_menu_feedback().try_out(PlayerSettings.Sound.MUSIC, 0, 1)

	assert_array(_ringing()).is_empty()


func test_for_nature_only_the_sticker_is_heard() -> void:
	_menu_feedback().try_out(PlayerSettings.Sound.NATURE, 4, 1)
	_run(FRAME)

	assert_dict(_heard).is_equal({&"Sticks": 1})
	assert_array(_ringing()).is_empty()


func test_there_is_a_note_for_every_volume_of_the_music() -> void:
	assert_int(_menu_feedback().notes.size()).is_equal(PlayerSettings.FULL_VOLUME)


func _menu_feedback() -> MenuFeedback:
	return _stack.get_node(^"%MenuFeedback")


## Returns the notes that are heard now.
func _ringing() -> Array[AudioStreamPlayer]:
	var ringing: Array[AudioStreamPlayer] = []
	for voice: AudioStreamPlayer in _menu_feedback().get_node(^"Notes/Harp").find_children(
		"*", "AudioStreamPlayer", true, false
	):
		if voice.playing:
			ringing.append(voice)
	return ringing


func _open_single_hole() -> void:
	var levels: Array[Level] = []
	for index: int in 12:
		levels.append(MadeLevels.level(StringName("level_%02d" % index), "Level %02d" % index))
	var library: LevelLibrary = MadeLevels.library_of(levels, FOLDER.path_join("made_levels"))
	var level_picture_library := LevelPictureLibrary.new(
		create_temp_dir("shipped"), create_temp_dir("saved")
	)
	var page: SingleHolePage = _stack.get_page(NotebookStack.SINGLE_HOLE)
	page.set_up(SingleHole.new(Progress.new(FOLDER), [], library), level_picture_library)
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	_run(SETTLED)
	_heard.clear()


## Moves the notebooks and their sounds, and listens.
func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stack._process(FRAME)
		for feedback: Feedback in _feedbacks:
			if feedback is NotebookFeedback:
				(feedback as NotebookFeedback)._process(FRAME)
			for event: Node in feedback.get_children():
				if event.has_node(^"Sound/Player"):
					_listen_to(event.name, event.get_node(^"Sound/Player") as ContactSoundPlayer)


func _listen_to(event: StringName, player: ContactSoundPlayer) -> void:
	if player.state == ContactSoundPlayer.State.BURST:
		player.state = ContactSoundPlayer.State.SILENT
		_count(event)
		return
	player._process(FRAME)
	if player.get_volume() <= 0.0:
		_going_on.erase(player)
	elif player not in _going_on:
		_going_on.append(player)
		_count(event)


func _count(event: StringName) -> void:
	var so_far: int = _heard.get(event, 0)
	_heard[event] = so_far + 1


func _on(place: Vector2) -> Vector2:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(screen.x / 2.0 + place.x, screen.y - place.y)
