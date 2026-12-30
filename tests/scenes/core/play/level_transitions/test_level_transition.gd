extends GdUnitTestSuite
## LevelTransition, with a kind made for the test: whatever the kind, the hole leaves, the level
## changes and the next one arrives, in that order; the change happens under a picture; a long frame
## does not make it jump; hurried, it goes by faster; and stopped, everything is in its place and it
## never says it arrived. FLOW-07, ARC-34.

const SNAPSHOT: PackedScene = preload("res://scenes/core/play/level_snapshot/level_snapshot.tscn")
const LOOP: PackedScene = preload("res://scenes/core/play/level_game_loop/level_game_loop.tscn")
const HOLE: String = "res://resources/core/holes/tower_stair.json"
const FRAME: float = 1.0 / 60.0
const MOVE_TIME: float = 0.5
const LONG_FRAME: float = 5.0
const CHANGE: StringName = &"change"
const ARRIVED: StringName = &"arrived"

var _loop: LevelGameLoop
var _hud: LevelGameHud
var _snapshot: LevelSnapshot
var _transition: _Transition
## What happened, in order.
var _log: Array[StringName] = []


func before_test() -> void:
	_log = []
	_loop = auto_free(LOOP.instantiate())
	add_child(_loop)
	_loop.start({LevelGameLoop.HOLE: HOLE})
	_hud = _loop.get_node(^"%LevelGameHud")
	_snapshot = auto_free(SNAPSHOT.instantiate())
	add_child(_snapshot)
	_transition = auto_free(_Transition.new())
	_transition.snapshot = _snapshot
	_transition.events = _log
	add_child(_transition)
	_transition.arrived.connect(_log.append.bind(ARRIVED))


func test_the_hole_leaves_then_the_level_changes_then_the_next_one_arrives() -> void:
	_transition.go(_loop, _log.append.bind(CHANGE))
	assert_array(_log).is_equal([&"leave"])

	_run(MOVE_TIME * 3.0)

	assert_array(_log).is_equal([&"leave", CHANGE, &"arrive", &"settle", ARRIVED])
	assert_bool(_transition.is_under_way).is_false()


func test_the_level_changes_under_a_picture_that_is_gone_in_the_end() -> void:
	var covered: Array[float] = []
	_transition.go(_loop, func() -> void: covered.append(_snapshot.opacity))
	_run(MOVE_TIME * 3.0)

	assert_array(covered).is_equal([1.0])
	assert_float(_snapshot.opacity).is_equal(0.0)


func test_a_long_frame_does_not_jump_over_the_movement() -> void:
	_transition.go(_loop, _log.append.bind(CHANGE))
	_transition._process(LONG_FRAME)

	assert_array(_log).is_equal([&"leave"])


func test_stopped_half_way_it_puts_everything_in_place_and_never_arrives() -> void:
	_transition.go(_loop, _log.append.bind(CHANGE))
	_run(MOVE_TIME * 1.5)
	_transition.stop()

	assert_array(_log).is_equal([&"leave", CHANGE, &"arrive", &"settle"])
	assert_float(_snapshot.opacity).is_equal(0.0)
	assert_bool(_hud.visible).is_true()
	assert_bool(_transition.is_under_way).is_false()


func test_a_change_that_stops_it_brings_no_next_hole() -> void:
	_transition.go(_loop, _transition.stop)
	_run(MOVE_TIME * 1.5)

	assert_array(_log).is_equal([&"leave", &"settle"])
	assert_float(_snapshot.opacity).is_equal(0.0)


func test_hurried_the_rest_goes_by_faster_until_the_next_time() -> void:
	_transition.go(_loop, _log.append.bind(CHANGE))
	_transition.hurry()
	_run(MOVE_TIME / _transition.hurried_pace + FRAME * 2.0)

	assert_array(_log).contains([CHANGE])

	_transition.stop()
	_log.clear()
	_transition.go(_loop, _log.append.bind(CHANGE))
	_run(MOVE_TIME / _transition.hurried_pace + FRAME * 2.0)

	assert_array(_log).not_contains([CHANGE])


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		if _transition.is_under_way:
			_transition._process(FRAME)


## Waits while a hole leaves and while the next one arrives, and says so.
class _Transition:
	extends LevelTransition

	var events: Array[StringName]

	func _leave(tween: Tween) -> void:
		events.append(&"leave")
		tween.tween_interval(MOVE_TIME)

	func _arrive(tween: Tween) -> void:
		events.append(&"arrive")
		tween.tween_interval(MOVE_TIME)

	func _settle() -> void:
		events.append(&"settle")
