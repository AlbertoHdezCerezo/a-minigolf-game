extends GdUnitTestSuite
## BallMotionData: placing the ball at rest and sending it off. BALL-10, ARC-08.

var _motion: BallMotionData


func before_test() -> void:
	_motion = BallMotionData.new()


func test_a_new_ball_is_at_rest() -> void:
	assert_bool(_motion.is_at_rest).is_true()


func test_launch_sets_the_ball_moving() -> void:
	_motion.launch(Vector3(1.0, 0.0, 2.0))

	assert_vector(_motion.velocity).is_equal(Vector3(1.0, 0.0, 2.0))
	assert_bool(_motion.is_at_rest).is_false()


func test_rest_at_puts_a_moving_ball_still_at_the_point() -> void:
	_motion.launch(Vector3(1.0, 0.0, 2.0))
	_motion.is_grounded = false
	_motion.still_time = 0.2

	_motion.rest_at(Vector3(3.0, 0.5, -1.0))

	assert_vector(_motion.position).is_equal(Vector3(3.0, 0.5, -1.0))
	assert_vector(_motion.velocity).is_equal(Vector3.ZERO)
	assert_bool(_motion.is_grounded).is_true()
	assert_float(_motion.still_time).is_equal(0.0)
	assert_vector(_motion.still_point).is_equal(Vector3(3.0, 0.5, -1.0))
	assert_bool(_motion.is_at_rest).is_true()
