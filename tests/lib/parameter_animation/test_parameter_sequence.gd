extends GdUnitTestSuite
## ParameterSequence: it waits, moves in the time it is given and stops at its place; sent elsewhere
## halfway, it turns without a jump in its place or its speed. ARC-01.

const TOLERANCE: float = 0.001
const FRAME: float = 0.01


func test_it_stays_until_its_wait_is_over() -> void:
	var sequence := ParameterSequence.new(1.0)
	sequence.animate_value(5.0, 1.0, 0.5)

	_run(sequence, 0.45)

	assert_float(sequence.value).is_equal(1.0)
	assert_bool(sequence.is_moving()).is_true()


func test_it_is_at_its_place_when_its_time_is_over() -> void:
	var sequence := ParameterSequence.new(1.0)
	sequence.animate_value(5.0, 1.0, 0.5)

	_run(sequence, 1.55)

	assert_float(sequence.value).is_equal(5.0)
	assert_bool(sequence.is_moving()).is_false()


func test_from_rest_it_is_half_way_at_half_its_time() -> void:
	var sequence := ParameterSequence.new(0.0)
	sequence.animate_value(4.0, 1.0)

	_run(sequence, 0.5)

	assert_float(sequence.value).is_equal_approx(2.0, TOLERANCE)


func test_planned_moves_follow_one_another() -> void:
	var sequence := ParameterSequence.new(0.0)
	sequence.animate_value(4.0, 0.5)
	sequence.animate_value(-2.0, 0.5, 1.0)

	_run(sequence, 0.8)
	var after_the_first: float = sequence.value
	_run(sequence, 0.8)

	assert_float(after_the_first).is_equal(4.0)
	assert_float(sequence.value).is_equal(-2.0)


func test_sent_elsewhere_halfway_it_keeps_its_place_and_its_speed() -> void:
	var sequence := ParameterSequence.new(0.0)
	sequence.animate_value(4.0, 1.0)
	_run(sequence, 0.5)
	var value: float = sequence.value
	var velocity: float = sequence.velocity

	sequence.animate_value(0.0, 1.0)
	sequence.step(0.0001)

	assert_float(sequence.value).is_equal_approx(value, TOLERANCE)
	assert_float(sequence.velocity).is_equal_approx(velocity, 0.01)


func test_cancelled_it_forgets_what_waits_and_ends_the_move_under_way() -> void:
	var sequence := ParameterSequence.new(0.0)
	sequence.animate_value(4.0, 1.0)
	sequence.animate_value(9.0, 1.0, 2.0)
	_run(sequence, 0.5)

	sequence.cancel_waiting()
	_run(sequence, 4.0)

	assert_float(sequence.target).is_equal(4.0)
	assert_float(sequence.value).is_equal(4.0)


func test_without_a_duration_it_is_there_at_once_at_rest_with_nothing_planned() -> void:
	var sequence := ParameterSequence.new(0.0)
	sequence.animate_value(4.0, 1.0)
	sequence.animate_value(9.0, 1.0, 2.0)
	_run(sequence, 0.5)

	sequence.animate_value(7.0)

	assert_float(sequence.value).is_equal(7.0)
	assert_float(sequence.target).is_equal(7.0)
	assert_float(sequence.velocity).is_zero()
	assert_bool(sequence.is_moving()).is_false()


func _run(sequence: ParameterSequence, seconds: float) -> void:
	for index: int in roundi(seconds / FRAME):
		sequence.step(FRAME)
