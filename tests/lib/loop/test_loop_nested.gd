extends GdUnitTestSuite
## A Loop that holds loops, with the real GameLoop inside it: it plays them one after another
## and ends when they are done; it hears how each one ended; they know the loop they are in;
## only the innermost loop has its controller on, and only while every loop around it has the
## focus; they go when the loop that holds them goes. ARC-25.

const COURSE: StringName = &"course"
const LEVEL: StringName = &"level"
const MENU: StringName = &"menu"
const HOLED: StringName = &"holed"
const PLAYED: StringName = &"played"
const LEVELS: int = 2

var _game: GameLoop
var _finishes: Array[Array] = []


## Packs loops into scenes, for the suite and for the loops inside it.
class Scenes:
	static func of(loop: Loop) -> PackedScene:
		var scene := PackedScene.new()
		scene.pack(loop)
		loop.free()
		return scene


## A loop with a controller, that writes down the data it started with.
class LevelLoop:
	extends Loop
	var starts: Array[Dictionary] = []

	func _ready() -> void:
		controller = LoopController.new()
		add_child(controller)

	func _start(data: Dictionary) -> void:
		starts.append(data)


## Plays a number of levels, each from how the one before it ended, and then ends. It has a
## controller too, which must stay off.
class LevelsLoop:
	extends Loop
	var results: Array[Array] = []

	func _ready() -> void:
		controller = LoopController.new()
		add_child(controller)
		var levels := GameLoop.new()
		add_child(levels)
		nested_loop = levels
		nested_loop.add_loop(LEVEL, Scenes.of(LevelLoop.new()))
		nested_loop.finished.connect(_on_level_ended)

	func _start(_data: Dictionary) -> void:
		results = []
		nested_loop.start(LEVEL, {"number": 1})

	func _on_level_ended(outcome: StringName, data: Dictionary) -> void:
		results.append([outcome, data])
		if results.size() < LEVELS:
			nested_loop.start(LEVEL, {"number": results.size() + 1})
		else:
			end(PLAYED, {"levels": results.size()})


## A loop that plays one course inside itself.
class TourLoop:
	extends Loop

	func _ready() -> void:
		var courses := GameLoop.new()
		add_child(courses)
		nested_loop = courses
		nested_loop.add_loop(COURSE, Scenes.of(LevelsLoop.new()))

	func _start(_data: Dictionary) -> void:
		nested_loop.start(COURSE)


func before_test() -> void:
	_game = auto_free(GameLoop.new())
	add_child(_game)
	_game.add_loop(COURSE, Scenes.of(LevelsLoop.new()))
	_game.add_loop(MENU, Scenes.of(LevelLoop.new()))
	_finishes = []
	_game.finished.connect(
		func(outcome: StringName, data: Dictionary) -> void: _finishes.append([outcome, data])
	)


func test_a_loop_starts_the_first_loop_inside_it() -> void:
	_game.start(COURSE)

	assert_bool(_level().is_running).is_true()
	assert_array(_level().starts).is_equal([{"number": 1}])


func test_the_loops_inside_are_played_one_after_another() -> void:
	_game.start(COURSE)

	_level().end(HOLED)

	assert_bool(_level().is_running).is_true()
	assert_dict(_level().starts.back()).is_equal({"number": 2})
	assert_array(_finishes).is_empty()


func test_the_loop_outside_hears_how_each_loop_inside_ended() -> void:
	_game.start(COURSE)

	_level().end(HOLED, {"strokes": 3})

	assert_array(_course().results).is_equal([[HOLED, {"strokes": 3}]])


func test_the_loop_outside_ends_when_the_loops_inside_are_done() -> void:
	_game.start(COURSE)

	_level().end(HOLED)
	_level().end(HOLED)

	assert_bool(_course().is_running).is_false()
	assert_array(_finishes).is_equal([[PLAYED, {"levels": 2}]])


func test_a_loop_inside_knows_the_loop_it_is_in() -> void:
	_game.start(COURSE)

	assert_object(_level().parent_loop).is_same(_course())


func test_a_loop_of_the_main_loop_is_in_no_loop() -> void:
	_game.start(COURSE)

	assert_object(_course().parent_loop).is_null()


func test_only_the_innermost_loop_takes_input() -> void:
	_game.start(COURSE)

	assert_bool(_level().controller.enabled).is_true()
	assert_bool(_course().controller.enabled).is_false()


func test_the_next_loop_inside_takes_input() -> void:
	_game.start(COURSE)

	_level().end(HOLED)

	assert_bool(_level().controller.enabled).is_true()


func test_when_the_loops_around_lose_the_focus_the_innermost_takes_no_input() -> void:
	_game.start(COURSE)

	_game.has_focus = false

	assert_bool(_level().controller.enabled).is_false()


func test_when_the_loops_around_have_the_focus_back_the_innermost_takes_input() -> void:
	_game.start(COURSE)
	_game.has_focus = false

	_game.has_focus = true

	assert_bool(_level().controller.enabled).is_true()


func test_a_loop_started_inside_a_loop_without_the_focus_takes_no_input() -> void:
	_game.has_focus = false

	_game.start(COURSE)
	_level().end(HOLED)

	assert_bool(_level().is_running).is_true()
	assert_bool(_level().controller.enabled).is_false()


func test_the_focus_goes_through_every_loop_around() -> void:
	_game.add_loop(&"tour", Scenes.of(TourLoop.new()))
	_game.start(&"tour")
	var course: LevelsLoop = _game.get_active().nested_loop.get_active()
	var level: LevelLoop = course.nested_loop.get_active()
	assert_bool(level.controller.enabled).is_true()

	_game.has_focus = false

	assert_bool(level.controller.enabled).is_false()


func test_a_loop_that_ended_does_not_get_the_focus_back() -> void:
	_game.start(COURSE)
	_level().end(HOLED)
	_level().end(HOLED)

	_game.has_focus = false
	_game.has_focus = true

	assert_bool(_level().controller.enabled).is_false()


func test_a_loop_that_starts_again_plays_its_loops_again() -> void:
	_game.add_transition(COURSE, PLAYED, COURSE)
	_game.start(COURSE)

	_level().end(HOLED)
	_level().end(HOLED)

	assert_bool(_level().is_running).is_true()
	assert_dict(_level().starts.back()).is_equal({"number": 1})
	assert_bool(_level().controller.enabled).is_true()


func test_the_loops_inside_go_with_the_loop_that_holds_them() -> void:
	_game.start(COURSE)
	var level: LevelLoop = _level()

	_game.start(MENU)

	assert_bool(level.controller.enabled).is_false()
	await get_tree().process_frame
	assert_bool(is_instance_valid(level)).is_false()


func _course() -> LevelsLoop:
	return _game.get_active()


func _level() -> LevelLoop:
	return _course().nested_loop.get_active()
