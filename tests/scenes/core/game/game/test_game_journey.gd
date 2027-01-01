extends GdUnitTestSuite
## Game, for the way into the Journey and back: with a journey under way it opens on the level
## reached, as it was left, and a swipe or the Journey's page goes on from there; a new journey
## begins at the first level and keeps what is open; its end leads back to its page; and a level of
## Single Hole leaves it where it was. FLOW-01, FLOW-08, FRONT-01, FRONT-03, MODE-02, SAVE-01,
## ARC-30.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/core/game/game/game.tscn")
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s (#21).
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
## Long enough for the shot of these tests to finish.
const MAX_STEPS: int = 1200
const TOLERANCE: float = 0.0001
const NEAR: Vector3 = Vector3.ONE * 0.001
## Stops beside the tee.
const SHORT: float = 0.1
const ON_THE_LEVEL: Vector2 = Vector2(200.0, 400.0)
const PULLED: Vector2 = Vector2(200.0, 520.0)
## A level of Single Hole in another place than the second level of the Journey.
const PICKED: StringName = &"tower_stair"
## The biome of the second level of the Journey.
const DUSK: StringName = &"garden_at_dusk"
const PROGRESS: String = "user://test_game_journey"
const SETTINGS: String = "user://test_game_journey_settings"

var _device: PretendDevice
var _game: Game
var _course_loop: CourseLoop
var _level_loop: LevelGameLoop
var _menu_loop: MenuLoop
var _stack: NotebookStack
var _touch: FakeTouchScreen


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	PretendSettings.put_in_place(self, SETTINGS)
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_touch = FakeTouchScreen.new(get_viewport())
	_open_the_game()


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND
	SavedFolder.remove(PROGRESS)


func test_the_game_opens_on_the_level_reached_as_it_was_left() -> void:
	var at: Vector3 = await _leave_half_way()

	assert_str(_level_loop.hole.data.biome).is_equal(DUSK)
	assert_vector(_level_loop.hole.ball.global_position).is_equal_approx(at, NEAR)
	assert_int(_shots_shown()).is_equal(1)


func test_a_swipe_on_the_landing_page_goes_on_with_the_journey() -> void:
	var at: Vector3 = await _leave_half_way()
	_touch.press(0, ON_THE_LEVEL)
	_touch.drag(0, PULLED)
	_touch.cancel(0)

	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_bool(_level_loop.controller.enabled).is_true()
	assert_vector(_level_loop.hole.ball.global_position).is_equal_approx(at, NEAR)


func test_the_page_of_the_journey_goes_on_with_it() -> void:
	var at: Vector3 = await _leave_half_way()
	assert_str(_written_on_play()).is_equal("menu.journey.continue")
	assert_str(_written_on_the_journey(^"%NamePrint")).is_equal("Stair at dusk")

	_menu_loop.show_page(NotebookStack.JOURNEY)
	_journey_page().play_pressed.emit()

	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_bool(_level_loop.controller.enabled).is_true()
	assert_str(_level_loop.hole.data.biome).is_equal(DUSK)
	assert_vector(_level_loop.hole.ball.global_position).is_equal_approx(at, NEAR)


func test_the_page_of_the_journey_starts_one_for_a_new_player() -> void:
	assert_str(_written_on_play()).is_equal("menu.journey.start")
	_menu_loop.show_page(NotebookStack.JOURNEY)

	_journey_page().play_pressed.emit()

	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_bool(_level_loop.controller.enabled).is_true()
	_assert_ready_on_the_tee()


func test_a_new_journey_is_played_from_the_first_level_and_keeps_what_is_open() -> void:
	await _leave_half_way()
	_menu_loop.show_page(NotebookStack.JOURNEY)

	_journey_page().journey_reset_confirmed.emit()

	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_str(_level_loop.hole.data.biome).is_not_equal(DUSK)
	assert_bool(_level_loop.controller.enabled).is_true()
	_assert_ready_on_the_tee()
	var saved := Progress.new(PROGRESS)
	assert_object(saved.of_course(Journey.ID).current).is_null()
	assert_bool(saved.of_level(&"tower_stair").is_unlocked).is_true()


func test_at_the_end_of_the_journey_its_page_offers_to_start_another() -> void:
	await _leave_half_way()

	_end_the_level()

	assert_str(_stack.page).is_equal(NotebookStack.JOURNEY)
	assert_str(_written_on_play()).is_equal("menu.journey.start")
	assert_str(_written_on_the_journey(^"%NamePrint")).is_equal("Tower Stair")


func test_left_at_the_end_of_a_level_the_journey_stands_at_the_next_one() -> void:
	_menu_loop.show_page(NotebookStack.JOURNEY)
	_journey_page().play_pressed.emit()

	_end_the_level()

	assert_str(_stack.page).is_equal(NotebookStack.JOURNEY)
	assert_str(_level_loop.hole.data.biome).is_equal(DUSK)
	assert_str(_written_on_play()).is_equal("menu.journey.continue")
	assert_str(_written_on_the_journey(^"%NamePrint")).is_equal("Stair at dusk")


func test_a_level_completed_and_played_again_leaves_the_journey_at_the_next_one() -> void:
	_menu_loop.show_page(NotebookStack.JOURNEY)
	_journey_page().play_pressed.emit()
	_end_the_level(ResultLoop.RETRY)
	assert_bool(_level_loop.controller.enabled).is_true()
	_assert_ready_on_the_tee()

	_end_the_level(ResultLoop.RETRY)

	var saved := Progress.new(PROGRESS)
	assert_str(saved.of_course(Journey.ID).current.course_level).is_equal("stair_at_dusk")
	assert_array(saved.of_course(Journey.ID).results.levels.keys()).is_equal([PICKED])
	assert_int(saved.of_level(PICKED).best.size()).is_equal(2)


func test_left_from_the_pause_while_played_again_the_journey_stands_at_the_next_level() -> void:
	_menu_loop.show_page(NotebookStack.JOURNEY)
	_journey_page().play_pressed.emit()
	_end_the_level(ResultLoop.RETRY)
	(_level_loop.get_node(^"%LevelGameHud") as LevelGameHud).pause_pressed.emit()
	var pause: PauseLoop = _level_loop.get_node(^"%PauseLoop")
	(pause.get_node(^"%PauseSheet") as PauseSheet).leave_pressed.emit()

	assert_str(_stack.page).is_equal(NotebookStack.JOURNEY)
	assert_str(_written_on_the_journey(^"%NamePrint")).is_equal("Stair at dusk")


func test_a_level_of_single_hole_leaves_the_journey_where_it_was() -> void:
	var at: Vector3 = await _leave_half_way()
	_pick_level(PICKED)
	assert_str(_level_loop.hole.biome.resource_name).is_not_equal(_name_of(DUSK))
	_end_the_level()
	assert_str(_stack.page).is_equal(NotebookStack.SINGLE_HOLE)

	_menu_loop.show_page(NotebookStack.JOURNEY)

	assert_str(_level_loop.hole.biome.resource_name).is_equal(_name_of(DUSK))
	assert_vector(_level_loop.hole.ball.global_position).is_equal_approx(at, NEAR)
	assert_int(_shots_shown()).is_equal(1)
	assert_str(_written_on_play()).is_equal("menu.journey.continue")


## Leaves the second level of the Journey after a shot, and opens the game again. Returns where the
## ball lay.
func _leave_half_way() -> Vector3:
	_end_the_level(ResultLoop.NEXT)
	await _course_loop.transition.arrived
	_level_loop.controller.enabled = true
	_level_loop.hole.ball.shoot(Vector3.FORWARD * SHORT)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _level_loop.hole.ball.is_at_rest:
			break
	var at: Vector3 = _level_loop.hole.ball.global_position
	_game.queue_free()
	await get_tree().process_frame
	_open_the_game()
	return at


func _journey_page() -> JourneyPage:
	return _stack.get_page(NotebookStack.JOURNEY)


func _written_on_the_journey(path: NodePath) -> String:
	return (_journey_page().get_node(path) as LabelPrint).word


func _written_on_play() -> String:
	return (_journey_page().get_node(^"%Play") as LabelSticker).word


func _shots_shown() -> int:
	var shots: RollingText = _level_loop.get_node(^"%LevelGameHud").get_node(^"%Shots")
	return shots.text.to_int()


func _name_of(biome: StringName) -> String:
	var parsed: Parsed = BiomeLibrary.new().read(biome)
	var config: BiomeConfig = parsed.value
	return config.resource_name


func _pick_level(level: StringName) -> void:
	_device.is_motion_reduced = true
	_menu_loop.show_page(NotebookStack.SINGLE_HOLE)
	(_stack.get_page(NotebookStack.SINGLE_HOLE) as SingleHolePage).play_requested.emit(level)


## Completes the level at once, without playing it, and answers its result with [param then].
func _end_the_level(then: StringName = ResultLoop.LEFT) -> void:
	_level_loop.end(LevelGameLoop.COMPLETED, {LevelGameLoop.RESULT: LevelResult.new(1, 1.0, true)})
	_answer(then)


## Answers the result of the level, as its stickers do.
func _answer(outcome: StringName) -> void:
	(_course_loop.get_node(^"%ResultLoop") as ResultLoop).end(outcome)


func _assert_ready_on_the_tee() -> void:
	var hole: Hole = _level_loop.hole
	var tee: Vector3 = hole.build.tee.ball_position(hole.ball.config.radius)
	assert_bool(_level_loop.is_running).is_true()
	assert_int(_level_loop.get_status()).is_equal(LevelGameState.Status.READY)
	assert_vector(hole.ball.global_position).is_equal_approx(tee, Vector3.ONE * TOLERANCE)


## Opens the game, with what is saved.
func _open_the_game() -> void:
	_game = auto_free(MAIN_SCENE.instantiate())
	_game.progress = Progress.new(PROGRESS)
	add_child(_game)
	_course_loop = _game.get_node(^"%CourseLoop")
	_device.is_motion_reduced = false
	_level_loop = _course_loop.level_loop
	_menu_loop = _game.get_node(^"%MenuLoop")
	_stack = _menu_loop.get_node(^"%NotebookStack")
