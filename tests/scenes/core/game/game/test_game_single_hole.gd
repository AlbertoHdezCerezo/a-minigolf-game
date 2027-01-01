extends GdUnitTestSuite
## Game, for the levels of Single Hole: the one its page is about is ready behind it, and the
## Journey's is back once the page closes; one picked is played alone, starts again when it is
## failed and leads back to the list; and of it only the result is kept. MODE-03, FLOW-08, SAVE-02,
## ARC-30, ARC-34.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/core/game/game/game.tscn")
## A level in another place than the one behind the landing page.
const PICKED: StringName = &"stair_at_dusk"
const PROGRESS: String = "user://test_game_single_hole"
const SETTINGS: String = "user://test_game_single_hole_settings"

var _device: PretendDevice
var _course_loop: CourseLoop
var _level_loop: LevelGameLoop
var _menu_loop: MenuLoop
var _stack: NotebookStack


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	PretendSettings.put_in_place(self, SETTINGS)
	var game: Game = auto_free(MAIN_SCENE.instantiate())
	game.progress = Progress.new(PROGRESS)
	add_child(game)
	_course_loop = game.get_node(^"%CourseLoop")
	_level_loop = _course_loop.level_loop
	_menu_loop = game.get_node(^"%MenuLoop")
	_stack = _menu_loop.get_node(^"%NotebookStack")


func after_test() -> void:
	SavedFolder.remove(PROGRESS)


func test_the_level_single_hole_is_about_is_ready_behind_its_page() -> void:
	var before: String = _level_loop.hole.data.biome
	_device.is_motion_reduced = true
	_menu_loop.show_page(NotebookStack.SINGLE_HOLE)

	(_stack.get_page(NotebookStack.SINGLE_HOLE) as SingleHolePage).level_focused.emit(PICKED)

	assert_str(_level_loop.hole.data.biome).is_not_equal(before)
	assert_str(_stack.page).is_equal(NotebookStack.SINGLE_HOLE)
	assert_bool(_level_loop.controller.enabled).is_false()

	_menu_loop.show_page(NotebookStack.LANDING)
	assert_str(_level_loop.hole.data.biome).is_equal(before)


func test_a_level_picked_in_single_hole_is_played_in_its_biome_and_leads_back_to_the_list() -> void:
	_device.is_motion_reduced = true
	var biome_before: String = _level_loop.hole.biome.resource_name
	_menu_loop.show_page(NotebookStack.SINGLE_HOLE)

	(_stack.get_page(NotebookStack.SINGLE_HOLE) as SingleHolePage).play_requested.emit(PICKED)

	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_bool(_level_loop.controller.enabled).is_true()
	assert_str(_level_loop.hole.biome.resource_name).is_not_equal(biome_before)

	_end_the_level()
	assert_str(_stack.page).is_equal(NotebookStack.SINGLE_HOLE)

	_menu_loop.show_page(NotebookStack.LANDING)
	assert_str(_level_loop.hole.biome.resource_name).is_equal(biome_before)


func test_a_level_that_is_ready_is_played_as_it_is() -> void:
	_device.is_motion_reduced = true
	_menu_loop.show_page(NotebookStack.SINGLE_HOLE)
	var page: SingleHolePage = _stack.get_page(NotebookStack.SINGLE_HOLE)
	page.level_focused.emit(PICKED)
	var ready: Course = _course_loop.course

	page.play_requested.emit(PICKED)

	assert_object(_course_loop.course).is_same(ready)
	assert_bool(_level_loop.controller.enabled).is_true()


func test_a_failed_level_of_single_hole_starts_again() -> void:
	_pick_level(PICKED)

	_level_loop.end(LevelGameLoop.FAILED, {LevelGameLoop.RESULT: LevelResult.new(5, 9.0, false)})
	_answer(ResultLoop.RETRY)

	assert_str(_stack.page).is_equal(NotebookStack.AWAY)
	assert_bool(_level_loop.controller.enabled).is_true()
	assert_int(_level_loop.get_status()).is_equal(LevelGameState.Status.READY)


func test_of_a_level_of_single_hole_only_the_result_is_kept() -> void:
	_pick_level(PICKED)
	_end_the_level()

	var saved := Progress.new(PROGRESS)
	assert_int(saved.of_level(PICKED).best.size()).is_equal(1)
	assert_bool(saved.of_level(PICKED).is_unlocked).is_false()
	assert_dict(saved.of_course(Journey.ID).results.levels).is_empty()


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
