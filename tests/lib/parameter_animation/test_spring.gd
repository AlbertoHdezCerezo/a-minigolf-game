extends GdUnitTestSuite
## Spring: it goes to its target from wherever it is, passes it only when it is not fully
## damped, and moves the same whatever the frames last. ARC-01.

const TOLERANCE: float = 0.001
const RATE: float = 8.0


func test_it_arrives_at_its_target_and_rests_there() -> void:
	var spring := Spring.new(0.0, RATE)
	spring.target = 10.0

	_run(spring, 3.0, 1.0 / 60.0)

	assert_float(spring.value).is_equal_approx(10.0, TOLERANCE)
	assert_float(spring.velocity).is_equal_approx(0.0, TOLERANCE)


func test_fully_damped_it_never_passes_its_target() -> void:
	var spring := Spring.new(0.0, RATE, 1.0)
	spring.target = 10.0

	assert_float(_highest(spring)).is_less_equal(10.0)


func test_less_damped_it_swings_past_its_target() -> void:
	var spring := Spring.new(0.0, RATE, 0.4)
	spring.target = 10.0

	assert_float(_highest(spring)).is_greater(11.0)


func test_one_long_frame_moves_it_as_far_as_many_short_ones(
	damping: float, _test_parameters := [[0.4], [1.0]]
) -> void:
	var smooth := Spring.new(2.0, RATE, damping)
	var hitched := Spring.new(2.0, RATE, damping)
	smooth.target = 10.0
	hitched.target = 10.0

	_run(smooth, 0.2, 0.001)
	hitched.step(0.2)

	assert_float(hitched.value).is_equal_approx(smooth.value, TOLERANCE)
	assert_float(hitched.velocity).is_equal_approx(smooth.velocity, TOLERANCE)


func test_sent_elsewhere_halfway_it_keeps_its_place_and_its_speed() -> void:
	var spring := Spring.new(0.0, RATE)
	spring.target = 10.0
	spring.step(0.1)
	var value: float = spring.value
	var velocity: float = spring.velocity

	spring.target = -5.0
	spring.step(0.0001)

	assert_float(spring.value).is_equal_approx(value, 0.01)
	assert_float(spring.velocity).is_equal_approx(velocity, 0.2)


func test_it_is_moving_until_it_rests_at_its_target() -> void:
	var spring := Spring.new(0.0, RATE)
	assert_bool(spring.is_moving()).is_false()

	spring.target = 10.0
	assert_bool(spring.is_moving()).is_true()

	_run(spring, 5.0, 1.0 / 60.0)
	assert_bool(spring.is_moving()).is_false()


func test_passing_its_target_it_is_still_moving() -> void:
	var spring := Spring.new(10.0, RATE)
	spring.velocity = 5.0

	assert_bool(spring.is_moving()).is_true()


func test_put_somewhere_at_once_it_is_at_rest() -> void:
	var spring := Spring.new(0.0, RATE)
	spring.target = 10.0
	spring.step(0.1)

	spring.animate_value(3.0)
	spring.step(0.5)

	assert_float(spring.value).is_equal(3.0)


func _run(spring: Spring, seconds: float, frame: float) -> void:
	for index: int in roundi(seconds / frame):
		spring.step(frame)


func _highest(spring: Spring) -> float:
	var highest: float = spring.value
	for index: int in 180:
		spring.step(1.0 / 60.0)
		highest = maxf(highest, spring.value)
	return highest
