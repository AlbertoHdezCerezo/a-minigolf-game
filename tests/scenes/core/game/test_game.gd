extends GdUnitTestSuite
## Game: the real main scene, played without a screen. It opens on the landing page, with the level
## behind it and the ball on the tee; the first pull on the level is already the first shot; and
## holing out leads back to the landing page, with the level ready to play again. A level picked in
## Single Hole is played in its own biome and leads back to the list.
## MODE-03, FLOW-01, FLOW-02, FLOW-08, FRONT-01, ARC-17, ARC-30.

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
## How long the tests wait for the hole to end, in real milliseconds.
const END_TIMEOUT: int = 2000
const ON_THE_LEVEL: Vector2 = Vector2(200.0, 400.0)
const PULLED: Vector2 = Vector2(200.0, 520.0)
## How far over the foot of the screen a finger lands on the Journey.
const JOURNEY_OVER_FOOT: float = 184.0

var _level_loop: LevelGameLoop
var _menu_loop: MenuLoop
var _stack: NotebookStack
var _touch: FakeTouchScreen


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	var game: Game = auto_free(MAIN_SCENE.instantiate())
	add_child(game)
	_level_loop = game.get_node(^"%LevelGameLoop")
	_menu_loop = game.get_node(^"%MenuLoop")
	_stack = _menu_loop.get_node(^"%NotebookStack")
	_touch = FakeTouchScreen.new(get_viewport())


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_game_opens_on_the_landing_page_with_the_ball_on_the_tee() -> void:
	assert_str(_stack.page).is_equal(NotebookStack.LANDING)
	assert_str(_level_loop.level.data.name).is_equal("Tower Stair")
	_assert_ready_on_the_tee()


func test_only_the_menu_takes_input_on_the_landing_page() -> void:
	assert_bool(_menu_loop.controller.enabled).is_true()
	assert_bool(_level_loop.controller.enabled).is_false()


func test_the_first_pull_on_the_level_is_already_the_first_shot() -> void:
	var ball: Ball = _level_loop.level.ball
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
	var shot: ShotController = _level_loop.level.get_node(^"%ShotController")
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


func test_holing_out_leads_back_to_the_landing_page_ready_to_play_again() -> void:
	_touch.press(0, ON_THE_LEVEL)
	_touch.drag(0, PULLED)
	_touch.cancel(0)
	await get_tree().physics_frame

	var course: HoleBuild = _level_loop.level.course

	await _hole_out()
	await await_signal_on(_level_loop, "ended", [LevelGameLoop.HOLED, {}], END_TIMEOUT)

	assert_str(_stack.page).is_equal(NotebookStack.LANDING)
	assert_bool(_menu_loop.controller.enabled).is_true()
	assert_bool(_level_loop.controller.enabled).is_false()
	assert_object(_level_loop.level.course).is_same(course)
	_assert_ready_on_the_tee()


func test_a_level_picked_in_single_hole_is_played_in_its_biome_and_leads_back_to_the_list() -> void:
	_menu_loop.is_motion_reduced = true
	var biome_before: String = _level_loop.level.biome.resource_name
	_menu_loop.show_page(NotebookStack.SINGLE_HOLE)

	(_stack.get_page(NotebookStack.SINGLE_HOLE) as SingleHolePage).play_requested.emit(1)

	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_bool(_level_loop.controller.enabled).is_true()
	assert_str(_level_loop.level.biome.resource_name).is_not_equal(biome_before)

	await _hole_out()
	await await_signal_on(_level_loop, "ended", [LevelGameLoop.HOLED, {}], END_TIMEOUT)
	assert_str(_stack.page).is_equal(NotebookStack.SINGLE_HOLE)

	_menu_loop.show_page(NotebookStack.LANDING)
	assert_str(_level_loop.level.biome.resource_name).is_equal(biome_before)


func _assert_ready_on_the_tee() -> void:
	var level: Level = _level_loop.level
	var tee: Vector3 = level.course.tee.ball_position(level.ball.config.radius)
	assert_bool(_level_loop.is_running).is_true()
	assert_int(_level_loop.get_status()).is_equal(LevelGameState.Status.READY)
	assert_vector(level.ball.global_position).is_equal_approx(tee, Vector3.ONE * TOLERANCE)


## A slow shot from beside the cup, followed until the ball rests in it.
func _hole_out() -> void:
	var ball: Ball = _level_loop.level.ball
	var cup: Cup = _level_loop.level.course.cup
	ball.place_at(cup.global_position + Vector3(RUN_UP, ball.config.radius, 0.0))
	ball.shoot(Vector3.LEFT * SLOW)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)
