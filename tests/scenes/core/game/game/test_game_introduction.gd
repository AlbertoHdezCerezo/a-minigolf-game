extends GdUnitTestSuite
## Game: a level says its name as the menu gives way to it, over a ball that is already there: with
## the first pull on the level, or picked in Single Hole. Behind the menu it says nothing. RULE-07,
## FLOW-08.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/core/game/game/game.tscn")
const PROGRESS: String = "user://test_game_introduction"
const SETTINGS: String = "user://test_game_introduction_settings"
const ON_THE_LEVEL: Vector2 = Vector2(200.0, 400.0)
const PULLED: Vector2 = Vector2(200.0, 520.0)
## Long enough for the title to begin to open.
const A_MOMENT: float = 0.5

var _device: PretendDevice
var _level_loop: LevelGameLoop
var _menu_loop: MenuLoop
var _title: LevelTitle


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	PretendSettings.put_in_place(self, SETTINGS)
	var game: Game = auto_free(MAIN_SCENE.instantiate())
	game.progress = Progress.new(PROGRESS)
	add_child(game)
	_level_loop = (game.get_node(^"%CourseLoop") as CourseLoop).level_loop
	_menu_loop = game.get_node(^"%MenuLoop")
	_title = _level_loop.get_node(^"HudLayer/LevelTitle")


func after_test() -> void:
	SavedFolder.remove(PROGRESS)


func test_behind_the_menu_the_level_says_nothing() -> void:
	await get_tree().create_timer(A_MOMENT).timeout

	assert_bool(_title.visible).is_false()


func test_the_first_pull_on_the_level_brings_its_name_over_the_ball() -> void:
	var touch := FakeTouchScreen.new(get_viewport())
	touch.press(0, ON_THE_LEVEL)
	touch.drag(0, PULLED)
	await get_tree().create_timer(A_MOMENT).timeout

	assert_bool(_title.visible).is_true()
	assert_bool(_level_loop.hole.ball.shown.visible).is_true()

	touch.cancel(0)


func test_a_level_picked_in_single_hole_says_its_name() -> void:
	_device.is_motion_reduced = true
	_menu_loop.show_page(NotebookStack.SINGLE_HOLE)
	var stack: NotebookStack = _menu_loop.get_node(^"%NotebookStack")
	(stack.get_page(NotebookStack.SINGLE_HOLE) as SingleHolePage).play_requested.emit(
		&"stair_at_dusk"
	)
	await get_tree().create_timer(A_MOMENT).timeout

	assert_bool(_title.visible).is_true()
