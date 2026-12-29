extends GdUnitTestSuite
## Game: the real main scene, played without a screen. It opens on the landing page, with the level
## behind it and the ball on the tee; the first pull on the level is already the first shot; and
## holing out leads straight on through the Journey, whose end leads back to the landing page, with
## its first level ready to play again. A level picked in Single Hole is played alone in its own
## biome and leads back to the list. A failed level starts again, still under its limits, without
## going back to the menu. The place in sight is heard, and it is held while the game is in the
## background. What is played of the Journey is saved, and its completed levels are open for good;
## of a sample nothing is. MODE-02, MODE-03, MODE-04, FLOW-01, FLOW-02, FLOW-08, FRONT-01, SAVE-01,
## SAVE-02, SND-02, SND-03, SND-04, ARC-17, ARC-29, ARC-30, ARC-32, ARC-37.

const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/core/game/game.tscn")
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s (#21).
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
## Long enough for the shot of these tests to finish.
const MAX_STEPS: int = 1200
const TOLERANCE: float = 0.0001
## How far from the cup the shot at it starts, on the island green's open side.
const RUN_UP: float = 0.1
const SLOW: float = 0.6
## Stops beside the tee.
const SHORT: float = 0.1
const ON_THE_LEVEL: Vector2 = Vector2(200.0, 400.0)
const PULLED: Vector2 = Vector2(200.0, 520.0)
## How far over the foot of the screen a finger lands on the Journey.
const JOURNEY_OVER_FOOT: float = 184.0
## Levels of Single Hole: one in a place that is silent, and one in Garden at dusk, which sounds as
## the place behind the landing page does.
const SILENT_LEVEL: int = 1
const GARDEN_LEVEL: int = 4
const PROGRESS: String = "user://test_game"

var _course_loop: CourseLoop
var _game: Game
var _level_loop: LevelGameLoop
var _menu_loop: MenuLoop
var _stack: NotebookStack
var _touch: FakeTouchScreen
var _soundscape_player: SoundscapePlayer
var _audibility: Audibility
var _pictures: LevelPictures


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_game = auto_free(MAIN_SCENE.instantiate())
	var game: Game = _game
	game.progress = Progress.new(PROGRESS)
	add_child(game)
	_course_loop = game.get_node(^"%CourseLoop")
	_course_loop.is_motion_reduced = false
	_level_loop = _course_loop.level_loop
	_menu_loop = game.get_node(^"%MenuLoop")
	_stack = _menu_loop.get_node(^"%NotebookStack")
	_touch = FakeTouchScreen.new(get_viewport())
	_soundscape_player = game.get_node(^"%SoundscapePlayer")
	_audibility = game.get_node(^"%Audibility")
	_pictures = game.get_node(^"%LevelPictures")


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND
	SavedFolder.remove(PROGRESS)


func test_the_game_opens_on_the_landing_page_with_the_ball_on_the_tee() -> void:
	assert_str(_stack.page).is_equal(NotebookStack.LANDING)
	assert_str(_level_loop.hole.data.name).is_equal("Tower Stair")
	_assert_ready_on_the_tee()


func test_only_the_menu_takes_input_on_the_landing_page() -> void:
	assert_bool(_menu_loop.controller.enabled).is_true()
	assert_bool(_level_loop.controller.enabled).is_false()


func test_the_first_pull_on_the_level_is_already_the_first_shot() -> void:
	var ball: Ball = _level_loop.hole.ball
	var shots: Array[Vector3] = []
	ball.shot_taken.connect(func(velocity: Vector3) -> void: shots.append(velocity))
	await get_tree().physics_frame
	_touch.press(0, ON_THE_LEVEL)
	_touch.drag(0, ON_THE_LEVEL.lerp(PULLED, 0.5))
	_touch.drag(0, PULLED)

	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_bool(_level_loop.controller.enabled).is_true()
	assert_bool(_menu_loop.controller.enabled).is_false()

	_touch.release(0)
	for step: int in STEPS_PER_SECOND:
		await get_tree().physics_frame

	assert_int(shots.size()).is_equal(1)


func test_a_flick_that_only_shows_as_the_finger_lifts_is_the_first_shot_too() -> void:
	var fired: Array[AimData] = []
	var shot: ShotController = _level_loop.hole.get_node(^"%ShotController")
	shot.shot_released.connect(func(aim: AimData) -> void: fired.append(aim))
	await get_tree().physics_frame
	_touch.press(0, ON_THE_LEVEL)

	_touch.release_at(0, PULLED)

	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_int(fired.size()).is_equal(1)


func test_a_tap_on_a_notebook_opens_it_and_plays_nothing() -> void:
	_menu_loop.is_motion_reduced = true
	_menu_loop.start()
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_touch.tap(0, Vector2(screen.x / 2.0, screen.y - JOURNEY_OVER_FOOT))

	assert_str(_stack.page).is_equal(NotebookStack.JOURNEY)
	assert_bool(_level_loop.controller.enabled).is_false()


func test_the_journey_is_played_level_by_level_and_leads_back_to_the_landing_page() -> void:
	var first: String = _level_loop.hole.data.biome
	_touch.press(0, ON_THE_LEVEL)
	_touch.drag(0, PULLED)
	_touch.cancel(0)
	await get_tree().physics_frame

	await _complete_the_level()

	assert_str(_level_loop.hole.data.biome).is_not_equal(first)
	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_bool(_level_loop.controller.enabled).is_true()
	_assert_ready_on_the_tee()

	await _complete_the_level()

	assert_str(_level_loop.hole.data.biome).is_equal(first)
	assert_str(_stack.page).is_equal(NotebookStack.LANDING)
	assert_bool(_menu_loop.controller.enabled).is_true()
	assert_bool(_level_loop.controller.enabled).is_false()
	_assert_ready_on_the_tee()


func test_the_journey_is_kept_level_by_level_and_its_levels_open_for_good() -> void:
	_end_the_level()

	var saved := Progress.new(PROGRESS)
	assert_str(saved.of_course(Game.JOURNEY_ID).current().course_level).is_equal("stair_at_dusk")
	assert_int(saved.of_level(&"tower_stair").best.size()).is_equal(1)
	assert_bool(saved.of_level(&"tower_stair").is_unlocked).is_true()

	await _course_loop.transition.arrived
	_end_the_level()

	saved = Progress.new(PROGRESS)
	assert_object(saved.of_course(Game.JOURNEY_ID).current()).is_null()
	assert_bool(saved.of_level(&"stair_at_dusk").is_unlocked).is_true()


func test_a_shot_of_the_journey_is_kept_once_the_ball_rests() -> void:
	await get_tree().physics_frame
	_level_loop.controller.enabled = true
	_level_loop.hole.ball.shoot(Vector3.FORWARD * SHORT)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _level_loop.hole.ball.is_at_rest:
			break

	var reached: LevelProgress = Progress.new(PROGRESS).of_course(Game.JOURNEY_ID).current()
	assert_str(reached.course_level).is_equal("tower_stair")
	assert_int(reached.shots).is_equal(1)


func test_a_failed_level_of_the_journey_opens_nothing() -> void:
	_level_loop.end(LevelGameLoop.FAILED, {LevelGameLoop.RESULT: LevelResult.new(9, 9.0, false)})

	var record: LevelRecord = Progress.new(PROGRESS).of_level(&"tower_stair")
	assert_bool(record.is_unlocked).is_false()
	assert_array(record.best).is_empty()


func test_a_sample_of_single_hole_keeps_nothing() -> void:
	_pick_level(SILENT_LEVEL)
	_end_the_level()

	assert_bool(DirAccess.dir_exists_absolute(PROGRESS)).is_false()


func test_a_level_picked_in_single_hole_is_played_in_its_biome_and_leads_back_to_the_list() -> void:
	_menu_loop.is_motion_reduced = true
	var biome_before: String = _level_loop.hole.biome.resource_name
	_menu_loop.show_page(NotebookStack.SINGLE_HOLE)

	(_stack.get_page(NotebookStack.SINGLE_HOLE) as SingleHolePage).play_requested.emit(1)

	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_bool(_level_loop.controller.enabled).is_true()
	assert_str(_level_loop.hole.biome.resource_name).is_not_equal(biome_before)

	await _complete_the_level()
	assert_str(_stack.page).is_equal(NotebookStack.SINGLE_HOLE)

	_menu_loop.show_page(NotebookStack.LANDING)
	assert_str(_level_loop.hole.biome.resource_name).is_equal(biome_before)


func test_a_failed_level_starts_again_without_going_back_to_the_menu() -> void:
	var ends: Array[StringName] = []
	_level_loop.ended.connect(
		func(outcome: StringName, _data: Dictionary) -> void: ends.append(outcome)
	)
	var mode := LevelGameMode.new()
	mode.constraints = [ShotLimit.new(1)]
	_level_loop.start({LevelGameLoop.MODE: mode})
	_touch.press(0, ON_THE_LEVEL)
	_touch.drag(0, PULLED)
	_touch.cancel(0)
	await get_tree().physics_frame

	for attempt: int in 2:
		_level_loop.hole.ball.shoot(Vector3.LEFT * SLOW)
		await _step_until_ended(ends, attempt + 1)

		assert_str(_stack.page).is_equal(NotebookStack.AWAY)
		assert_bool(_level_loop.controller.enabled).is_true()
		_assert_ready_on_the_tee()

	assert_array(ends).is_equal([LevelGameLoop.FAILED, LevelGameLoop.FAILED])


func test_pictures_of_levels_are_drawn_behind_the_menu_and_never_during_a_level() -> void:
	assert_bool(_pictures.is_paused).is_false()

	_pick_level(GARDEN_LEVEL)
	assert_bool(_pictures.is_paused).is_true()

	_end_the_level()
	assert_bool(_pictures.is_paused).is_false()


func test_the_landing_page_has_the_nature_of_the_place_behind_it_and_no_music() -> void:
	await _let_fade()

	assert_array(_sounding()).has_size(1)
	assert_object(_sounding()[0]).is_instanceof(RecordingLayerPlayer)


func test_the_music_comes_in_with_the_level_and_leaves_with_it() -> void:
	_pick_level(GARDEN_LEVEL)
	await _let_fade()
	assert_array(_sounding()).has_size(2)

	_end_the_level()
	await _let_fade()
	assert_array(_sounding()).has_size(1)


func test_a_level_in_a_place_with_the_same_soundscape_goes_on_with_it() -> void:
	await _let_fade()
	var sounding: Array[SoundscapeLayerPlayer] = _sounding()

	_pick_level(GARDEN_LEVEL)
	await _let_fade()

	assert_array(_sounding()).contains(sounding)


func test_a_silent_place_fades_the_sound_out_and_the_landing_page_brings_it_back() -> void:
	await _let_fade()

	_pick_level(SILENT_LEVEL)
	await _let_fade()
	assert_array(_sounding()).is_empty()

	_end_the_level()
	_menu_loop.show_page(NotebookStack.LANDING)
	await _let_fade()
	assert_array(_sounding()).has_size(1)


func test_the_sound_is_held_in_the_background_and_goes_on_after_it() -> void:
	await _let_fade()
	var sounding: Array[SoundscapeLayerPlayer] = _sounding()

	_audibility.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_bool(_soundscape_player.can_process()).is_false()

	_audibility.notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_bool(_soundscape_player.can_process()).is_true()
	assert_array(_sounding()).is_equal(sounding)


func _pick_level(index: int) -> void:
	_menu_loop.is_motion_reduced = true
	_menu_loop.show_page(NotebookStack.SINGLE_HOLE)
	(_stack.get_page(NotebookStack.SINGLE_HOLE) as SingleHolePage).play_requested.emit(index)


## Completes the level at once, without playing it.
func _end_the_level() -> void:
	_level_loop.end(LevelGameLoop.COMPLETED, {LevelGameLoop.RESULT: LevelResult.new(1, 1.0, true)})


func _complete_the_level() -> void:
	await _hole_out()
	await get_tree().create_timer(_level_loop.hole_out_delay * 2.0).timeout
	if _course_loop.transition.is_under_way:
		await _course_loop.transition.arrived


func _let_fade() -> void:
	await get_tree().create_timer(_soundscape_player.fade_seconds * 1.5).timeout


## The players of the layers that are heard.
func _sounding() -> Array[SoundscapeLayerPlayer]:
	var players: Array[SoundscapeLayerPlayer] = []
	for node: Node in _soundscape_player.find_children("*", "Node", true, false):
		if node is SoundscapeLayerPlayer:
			var player: SoundscapeLayerPlayer = node
			if player.loudness > 0.0:
				players.append(player)
	return players


func _assert_ready_on_the_tee() -> void:
	var hole: Hole = _level_loop.hole
	var tee: Vector3 = hole.build.tee.ball_position(hole.ball.config.radius)
	assert_bool(_level_loop.is_running).is_true()
	assert_int(_level_loop.get_status()).is_equal(LevelGameState.Status.READY)
	assert_vector(hole.ball.global_position).is_equal_approx(tee, Vector3.ONE * TOLERANCE)


## A slow shot from beside the cup, followed until the ball rests in it.
func _hole_out() -> void:
	var ball: Ball = _level_loop.hole.ball
	var cup: Cup = _level_loop.hole.build.cup
	ball.place_at(cup.global_position + Vector3(RUN_UP, ball.config.radius, 0.0))
	ball.shoot(Vector3.LEFT * SLOW)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)


## Steps until the level has ended [param count] times. One that never does fails the test.
func _step_until_ended(ends: Array[StringName], count: int) -> void:
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if ends.size() >= count:
			return
	fail("The level did not end within %d steps." % MAX_STEPS)
