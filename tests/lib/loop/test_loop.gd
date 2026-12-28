extends GdUnitTestSuite
## Loop: starting runs its own start with the data it was given; ending runs its own tidying
## up and says how it ended, once; a loop that is not running does not
## end; its controller is on while it has the focus, unless it holds loops. ARC-17, ARC-25.

const OVER: StringName = &"over"

var _loop: RecordingLoop
var _ends: Array[Array] = []


## A loop that writes down what it was asked to do.
class RecordingLoop:
	extends Loop
	var starts: Array[Dictionary] = []
	var tidied: int = 0

	func _start(data: Dictionary) -> void:
		starts.append(data)

	func _end() -> void:
		tidied += 1


func before_test() -> void:
	_loop = auto_free(RecordingLoop.new())
	_ends = []
	_loop.ended.connect(
		func(outcome: StringName, data: Dictionary) -> void: _ends.append([outcome, data])
	)


func test_a_new_loop_is_not_running() -> void:
	assert_bool(_loop.is_running).is_false()


func test_starting_runs_the_loops_own_start_with_the_data() -> void:
	_loop.start({"level": 3})

	assert_bool(_loop.is_running).is_true()
	assert_array(_loop.starts).is_equal([{"level": 3}])


func test_ending_tidies_up_and_says_how_it_ended() -> void:
	_loop.start()

	_loop.end(OVER, {"strokes": 2})

	assert_bool(_loop.is_running).is_false()
	assert_int(_loop.tidied).is_equal(1)
	assert_array(_ends).is_equal([[OVER, {"strokes": 2}]])


func test_a_loop_ends_once() -> void:
	_loop.start()
	_loop.end(OVER)

	_loop.end(OVER)

	assert_int(_loop.tidied).is_equal(1)
	assert_int(_ends.size()).is_equal(1)


func test_a_loop_that_never_started_does_not_end() -> void:
	_loop.end(OVER)

	assert_array(_ends).is_empty()


func test_a_loop_that_ended_can_start_again() -> void:
	_loop.start()
	_loop.end(OVER)

	_loop.start()

	assert_bool(_loop.is_running).is_true()
	assert_int(_loop.starts.size()).is_equal(2)


func test_its_controller_is_on_while_it_has_the_focus() -> void:
	_loop.controller = auto_free(LoopController.new())

	_loop.has_focus = true
	assert_bool(_loop.controller.enabled).is_true()

	_loop.has_focus = false
	assert_bool(_loop.controller.enabled).is_false()


func test_given_loops_to_hold_it_turns_its_controller_off() -> void:
	_loop.controller = auto_free(LoopController.new())
	_loop.has_focus = true

	_loop.nested_loop = auto_free(GameLoop.new())

	assert_bool(_loop.controller.enabled).is_false()
	assert_bool(_loop.nested_loop.has_focus).is_true()
