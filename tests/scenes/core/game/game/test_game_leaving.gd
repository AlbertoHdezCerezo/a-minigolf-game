extends GdUnitTestSuite
## Game, for leaving a level from its pause: the Journey goes back to its page and goes on from
## where the ball last lay, also when it was left in the middle of a roll; a level of Single Hole
## goes back to its page, is dropped and adds no score. FLOW-06, FLOW-09, SAVE-01, SAVE-02.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/core/game/game/game.tscn")
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1200
const NEAR: Vector3 = Vector3.ONE * 0.001
const SHORT: float = 0.1
const PICKED: StringName = &"tower_stair"
const PROGRESS: String = "user://test_game_leaving"
const SETTINGS: String = "user://test_game_leaving_settings"

var _device: PretendDevice
var _level_loop: LevelGameLoop
var _menu_loop: MenuLoop
var _stack: NotebookStack


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	PretendSettings.put_in_place(self, SETTINGS)
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	var game: Game = auto_free(MAIN_SCENE.instantiate())
	game.progress = Progress.new(PROGRESS)
	add_child(game)
	_level_loop = (game.get_node(^"%CourseLoop") as CourseLoop).level_loop
	_menu_loop = game.get_node(^"%MenuLoop")
	_device.is_motion_reduced = true
	_stack = _menu_loop.get_node(^"%NotebookStack")


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND
	SavedFolder.remove(PROGRESS)


func test_the_journey_goes_on_from_where_the_ball_lay() -> void:
	_play_the_journey()
	var at: Vector3 = await _shoot_short()
	_leave()

	assert_str(_stack.page).is_equal(NotebookStack.JOURNEY)
	assert_bool(_level_loop.controller.enabled).is_false()

	_play_the_journey()

	assert_vector(_level_loop.hole.ball.global_position).is_equal_approx(at, NEAR)
	assert_int(_shots_shown()).is_equal(1)
	assert_bool(_level_loop.controller.enabled).is_true()


func test_left_in_the_middle_of_a_roll_the_journey_goes_on_from_before_the_shot() -> void:
	_play_the_journey()
	var at: Vector3 = await _shoot_short()
	_level_loop.hole.ball.shoot(Vector3.FORWARD * SHORT)
	for i: int in 5:
		await get_tree().physics_frame
	_leave()
	_play_the_journey()

	assert_vector(_level_loop.hole.ball.global_position).is_equal_approx(at, NEAR)
	assert_int(_shots_shown()).is_equal(1)


func test_a_level_of_single_hole_is_dropped_and_adds_no_score() -> void:
	_pick_a_level()
	await get_tree().physics_frame
	var tee: Vector3 = _level_loop.hole.ball.global_position
	await _shoot_short()
	_leave()

	assert_str(_stack.page).is_equal(NotebookStack.SINGLE_HOLE)
	assert_array(DirAccess.get_files_at(PROGRESS.path_join("levels"))).is_empty()

	_pick_a_level()
	assert_vector(_level_loop.hole.ball.global_position).is_equal_approx(tee, NEAR)
	assert_int(_shots_shown()).is_equal(0)


func _play_the_journey() -> void:
	_menu_loop.show_page(NotebookStack.JOURNEY)
	(_stack.get_page(NotebookStack.JOURNEY) as JourneyPage).play_pressed.emit()


func _pick_a_level() -> void:
	_menu_loop.show_page(NotebookStack.SINGLE_HOLE)
	(_stack.get_page(NotebookStack.SINGLE_HOLE) as SingleHolePage).play_requested.emit(PICKED)


## Pauses the level and leaves it, as the button and the sticker do.
func _leave() -> void:
	(_level_loop.get_node(^"%LevelGameHud") as LevelGameHud).pause_pressed.emit()
	var pause: PauseLoop = _level_loop.get_node(^"%PauseLoop")
	assert_bool(pause.is_running).is_true()
	(pause.get_node(^"%PauseSheet") as PauseSheet).leave_pressed.emit()


## Returns where the ball comes to rest.
func _shoot_short() -> Vector3:
	var ball: Ball = _level_loop.hole.ball
	await get_tree().physics_frame
	ball.shoot(Vector3.FORWARD * SHORT)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if ball.is_at_rest:
			break
	return ball.global_position


func _shots_shown() -> int:
	var shots: RollingText = _level_loop.get_node(^"%LevelGameHud").get_node(^"%Shots")
	return shots.text.to_int()
