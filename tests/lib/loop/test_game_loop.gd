extends GdUnitTestSuite
## GameLoop: it plays the loop it is told to start, as its child; when that loop ends, the
## transition for its outcome starts the next loop with the data, and the old loop is freed;
## a loop that follows itself starts again without being rebuilt; an outcome that leads
## nowhere finishes the game. ARC-17.

const MENU: StringName = &"menu"
const LEVEL: StringName = &"level"
const PICKED: StringName = &"picked"
const DONE: StringName = &"done"
const AGAIN: StringName = &"again"

var _game: GameLoop
var _changes: Array[Loop] = []
var _finishes: Array[bool] = []


## A loop that writes down the data it started with.
class RecordingLoop:
	extends Loop
	var starts: Array[Dictionary] = []

	func _start(data: Dictionary) -> void:
		starts.append(data)


func before_test() -> void:
	_game = auto_free(GameLoop.new())
	add_child(_game)
	_game.add_loop(MENU, _scene_of_a_loop())
	_game.add_loop(LEVEL, _scene_of_a_loop())
	_game.add_transition(MENU, PICKED, LEVEL)
	_game.add_transition(LEVEL, AGAIN, LEVEL)
	_changes = []
	_finishes = []
	_game.loop_changed.connect(func(loop: Loop) -> void: _changes.append(loop))
	_game.finished.connect(func() -> void: _finishes.append(true))


func test_no_loop_is_played_before_the_first_start() -> void:
	assert_object(_game.get_active()).is_null()


func test_starting_plays_the_loop_as_a_child_with_the_data() -> void:
	_game.start(MENU, {"from": "launch"})

	var menu: RecordingLoop = _game.get_active()
	assert_object(menu.get_parent()).is_same(_game)
	assert_bool(menu.is_running).is_true()
	assert_array(menu.starts).is_equal([{"from": "launch"}])
	assert_array(_changes).is_equal([menu])


func test_an_outcome_with_a_transition_starts_the_next_loop_with_the_data() -> void:
	_game.start(MENU)
	var menu: RecordingLoop = _game.get_active()

	menu.end(PICKED, {"level": 3})

	var level: RecordingLoop = _game.get_active()
	assert_object(level).is_not_same(menu)
	assert_array(level.starts).is_equal([{"level": 3}])
	assert_array(_changes).is_equal([menu, level])
	assert_array(_finishes).is_empty()


func test_the_loop_that_ended_is_freed() -> void:
	_game.start(MENU)
	var menu: Loop = _game.get_active()

	menu.end(PICKED)
	await get_tree().process_frame

	assert_bool(is_instance_valid(menu)).is_false()
	assert_int(_game.get_child_count()).is_equal(1)


func test_a_loop_that_follows_itself_starts_again_without_being_rebuilt() -> void:
	_game.start(LEVEL)
	var level: RecordingLoop = _game.get_active()

	level.end(AGAIN)

	assert_object(_game.get_active()).is_same(level)
	assert_bool(level.is_running).is_true()
	assert_int(level.starts.size()).is_equal(2)
	assert_array(_changes).is_equal([level])


func test_an_outcome_that_leads_nowhere_finishes_the_game() -> void:
	_game.start(LEVEL)

	_game.get_active().end(DONE)

	assert_int(_finishes.size()).is_equal(1)


func test_a_loop_that_was_replaced_is_no_longer_listened_to() -> void:
	_game.start(MENU)
	var menu: Loop = _game.get_active()
	_game.start(LEVEL)

	menu.start()
	menu.end(DONE)

	assert_array(_finishes).is_empty()


func test_starting_a_loop_nobody_added_is_an_error() -> void:
	await (
		assert_error(func() -> void: _game.start(&"options"))
		. is_push_error("GameLoop: no loop is named 'options'.")
	)

	assert_object(_game.get_active()).is_null()


func test_a_scene_that_is_not_a_loop_is_an_error_and_changes_nothing() -> void:
	var plain_node: Node = auto_free(Node.new())
	var scene := PackedScene.new()
	scene.pack(plain_node)
	_game.add_loop(&"options", scene)
	_game.start(MENU)
	var menu: Loop = _game.get_active()

	await (
		assert_error(func() -> void: _game.start(&"options"))
		. is_push_error("GameLoop: the scene of 'options' is not a Loop.")
	)

	assert_object(_game.get_active()).is_same(menu)


func _scene_of_a_loop() -> PackedScene:
	var loop: RecordingLoop = auto_free(RecordingLoop.new())
	var scene := PackedScene.new()
	scene.pack(loop)
	return scene
