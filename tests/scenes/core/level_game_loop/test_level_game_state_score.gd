extends GdUnitTestSuite
## LevelGameState's score: it counts the shots taken, and the time from the first shot until
## the ball is holed, and says each new shot and each new second once. A reset puts both back
## to zero, and the time waits for a shot again. FLOW-03, FLOW-05, CODE-04, ARC-14.

const TOLERANCE: float = 0.0001

var _state: LevelGameState
var _shot_counts: Array[int] = []
var _seconds: Array[int] = []


func before_test() -> void:
	_state = LevelGameState.new()
	_shot_counts = []
	_seconds = []
	_state.shots_changed.connect(func(shots: int) -> void: _shot_counts.append(shots))
	_state.seconds_changed.connect(func(seconds: int) -> void: _seconds.append(seconds))


func test_a_hole_starts_with_no_shot_and_no_time() -> void:
	assert_int(_state.shots).is_equal(0)
	assert_float(_state.elapsed).is_equal_approx(0.0, TOLERANCE)


func test_each_shot_counts_once() -> void:
	_state.ball_shot()
	_state.ball_stopped()

	_state.ball_shot()

	assert_int(_state.shots).is_equal(2)
	assert_array(_shot_counts).is_equal([1, 2])


func test_the_time_waits_for_the_first_shot() -> void:
	_state.tick(5.0)

	assert_float(_state.elapsed).is_equal_approx(0.0, TOLERANCE)
	assert_array(_seconds).is_empty()


func test_the_time_runs_after_the_first_shot_while_the_ball_rolls_and_rests() -> void:
	_state.ball_shot()
	_state.tick(0.75)
	_state.ball_stopped()

	_state.tick(0.75)

	assert_float(_state.elapsed).is_equal_approx(1.5, TOLERANCE)


func test_each_new_second_is_reported_once() -> void:
	_state.ball_shot()

	_state.tick(0.6)
	_state.tick(0.6)
	_state.tick(0.6)
	_state.tick(0.6)

	assert_array(_seconds).is_equal([1, 2])


func test_the_time_stops_when_the_ball_is_holed() -> void:
	_state.ball_shot()
	_state.tick(2.5)
	_state.ball_entered_cup()
	_state.ball_stopped()

	_state.tick(4.0)

	assert_float(_state.elapsed).is_equal_approx(2.5, TOLERANCE)


func test_a_reset_puts_the_shots_and_the_time_back_to_zero() -> void:
	_state.ball_shot()
	_state.tick(2.5)

	_state.reset()

	assert_int(_state.shots).is_equal(0)
	assert_float(_state.elapsed).is_equal_approx(0.0, TOLERANCE)
	assert_array(_shot_counts).is_equal([1, 0])
	assert_array(_seconds).is_equal([2, 0])


func test_the_time_waits_for_a_shot_again_after_a_reset() -> void:
	_state.ball_shot()
	_state.tick(2.5)
	_state.reset()

	_state.tick(3.0)

	assert_float(_state.elapsed).is_equal_approx(0.0, TOLERANCE)


func test_a_hole_that_goes_on_has_its_shots_and_its_time_at_once() -> void:
	_state.resume(3, 12.5)

	assert_array(_shot_counts).is_equal([3])
	assert_array(_seconds).is_equal([12])
	_state.ball_shot()
	assert_int(_state.shots).is_equal(4)


func test_a_reset_of_a_fresh_hole_reports_nothing() -> void:
	_state.reset()

	assert_array(_shot_counts).is_empty()
	assert_array(_seconds).is_empty()
