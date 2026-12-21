extends GdUnitTestSuite
## LevelGameState: told what the ball, the cup and the level report, it says what is going on
## in the hole, and says each change once. FLOW-02, FLOW-04, BALL-05, CODE-04, ARC-14.

var _state: LevelGameState
var _changes: Array[LevelGameState.Status] = []


func before_test() -> void:
	_state = LevelGameState.new()
	_changes = []
	_state.changed.connect(func(status: LevelGameState.Status) -> void: _changes.append(status))


func test_a_hole_starts_ready_for_a_shot() -> void:
	assert_int(_state.status).is_equal(LevelGameState.Status.READY)


func test_a_shot_sets_the_ball_rolling() -> void:
	_state.ball_shot()

	assert_int(_state.status).is_equal(LevelGameState.Status.ROLLING)
	assert_array(_changes).is_equal([LevelGameState.Status.ROLLING])


func test_a_ball_that_stops_on_the_course_is_ready_again() -> void:
	_state.ball_shot()

	_state.ball_stopped()

	assert_int(_state.status).is_equal(LevelGameState.Status.READY)
	assert_array(_changes).is_equal([LevelGameState.Status.ROLLING, LevelGameState.Status.READY])


func test_a_ball_that_stops_in_the_cup_is_holed() -> void:
	_state.ball_shot()
	_state.ball_entered_cup()

	_state.ball_stopped()

	assert_int(_state.status).is_equal(LevelGameState.Status.HOLED)
	assert_array(_changes).is_equal([LevelGameState.Status.ROLLING, LevelGameState.Status.HOLED])


func test_a_ball_in_the_cup_is_not_holed_while_it_moves() -> void:
	_state.ball_shot()

	_state.ball_entered_cup()

	assert_int(_state.status).is_equal(LevelGameState.Status.ROLLING)


func test_a_ball_that_lips_out_and_stops_on_the_course_is_not_holed() -> void:
	_state.ball_shot()
	_state.ball_entered_cup()
	_state.ball_left_cup()

	_state.ball_stopped()

	assert_int(_state.status).is_equal(LevelGameState.Status.READY)


func test_a_ball_that_falls_out_is_lost() -> void:
	_state.ball_shot()

	_state.ball_fell_out()

	assert_int(_state.status).is_equal(LevelGameState.Status.LOST)
	assert_array(_changes).is_equal([LevelGameState.Status.ROLLING, LevelGameState.Status.LOST])


func test_a_lost_ball_stays_lost_when_it_stops() -> void:
	_state.ball_shot()
	_state.ball_fell_out()

	_state.ball_stopped()

	assert_int(_state.status).is_equal(LevelGameState.Status.LOST)


func test_a_reset_makes_a_lost_hole_ready() -> void:
	_state.ball_shot()
	_state.ball_fell_out()

	_state.reset()

	assert_int(_state.status).is_equal(LevelGameState.Status.READY)


func test_a_reset_forgets_the_ball_was_in_the_cup() -> void:
	_state.ball_shot()
	_state.ball_entered_cup()
	_state.reset()
	_state.ball_shot()

	_state.ball_stopped()

	assert_int(_state.status).is_equal(LevelGameState.Status.READY)


func test_the_same_report_twice_changes_the_status_once() -> void:
	_state.ball_shot()
	_state.ball_fell_out()

	_state.ball_fell_out()

	assert_array(_changes).is_equal([LevelGameState.Status.ROLLING, LevelGameState.Status.LOST])
