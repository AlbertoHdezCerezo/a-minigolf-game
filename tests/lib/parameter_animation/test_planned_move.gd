extends GdUnitTestSuite
## PlannedMove: it waits, moves in the time it is given and stops at its place; sent elsewhere
## halfway, it turns without a jump in its place or its speed. ARC-01.

const TOLERANCE: float = 0.001
const FRAME: float = 0.01


func test_it_stays_until_its_wait_is_over() -> void:
	var move := PlannedMove.new(1.0)
	move.send(5.0, 0.5, 1.0)

	_run(move, 0.45)

	assert_float(move.value).is_equal(1.0)
	assert_bool(move.is_moving()).is_true()


func test_it_is_at_its_place_when_its_time_is_over() -> void:
	var move := PlannedMove.new(1.0)
	move.send(5.0, 0.5, 1.0)

	_run(move, 1.55)

	assert_float(move.value).is_equal(5.0)
	assert_bool(move.is_moving()).is_false()


func test_from_rest_it_is_half_way_at_half_its_time() -> void:
	var move := PlannedMove.new(0.0)
	move.send(4.0, 0.0, 1.0)

	_run(move, 0.5)

	assert_float(move.value).is_equal_approx(2.0, TOLERANCE)


func test_planned_moves_follow_one_another() -> void:
	var move := PlannedMove.new(0.0)
	move.send(4.0, 0.0, 0.5)
	move.send(-2.0, 1.0, 0.5)

	_run(move, 0.8)
	var after_the_first: float = move.value
	_run(move, 0.8)

	assert_float(after_the_first).is_equal(4.0)
	assert_float(move.value).is_equal(-2.0)


func test_sent_elsewhere_halfway_it_keeps_its_place_and_its_speed() -> void:
	var move := PlannedMove.new(0.0)
	move.send(4.0, 0.0, 1.0)
	_run(move, 0.5)
	var value: float = move.value
	var velocity: float = move.velocity

	move.send(0.0, 0.0, 1.0)
	move.step(0.0001)

	assert_float(move.value).is_equal_approx(value, TOLERANCE)
	assert_float(move.velocity).is_equal_approx(velocity, 0.01)


func test_cleared_it_forgets_what_waits_and_ends_the_move_under_way() -> void:
	var move := PlannedMove.new(0.0)
	move.send(4.0, 0.0, 1.0)
	move.send(9.0, 2.0, 1.0)
	_run(move, 0.5)

	move.clear()
	_run(move, 4.0)

	assert_float(move.target).is_equal(4.0)
	assert_float(move.value).is_equal(4.0)


func test_held_it_stops_where_it_is_put() -> void:
	var move := PlannedMove.new(0.0)
	move.send(4.0, 0.0, 1.0)
	_run(move, 0.5)

	move.hold(7.0)
	_run(move, 1.0)

	assert_float(move.value).is_equal(7.0)


func _run(move: PlannedMove, seconds: float) -> void:
	for index: int in roundi(seconds / FRAME):
		move.step(FRAME)
