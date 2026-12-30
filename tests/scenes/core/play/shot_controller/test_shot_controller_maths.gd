extends GdUnitTestSuite
## ShotController's shot maths and the AimData that reads them: armed past the cancel
## distance, no power up to it, full power from the max-power distance on, a curve in
## between, a velocity along the shot's direction, and an aim worked out from the ball, the
## pull and the config. SHOT-01, SHOT-02, ARC-12.

const TOLERANCE: float = 0.0001

var _config: ShotConfig


func before_test() -> void:
	_config = ShotConfig.new()
	_config.cancel_distance = 0.1
	_config.max_power_distance = 0.5
	_config.power_exponent = 1.0
	_config.max_speed = 4.0


func test_a_pull_inside_the_cancel_distance_has_no_power() -> void:
	assert_float(ShotController.power_at(0.05, _config)).is_equal(0.0)


func test_a_pull_at_the_cancel_distance_has_no_power() -> void:
	assert_float(ShotController.power_at(0.1, _config)).is_equal(0.0)


func test_power_grows_evenly_between_the_two_distances() -> void:
	assert_float(ShotController.power_at(0.2, _config)).is_equal_approx(0.25, TOLERANCE)
	assert_float(ShotController.power_at(0.3, _config)).is_equal_approx(0.5, TOLERANCE)


func test_a_pull_at_the_max_power_distance_has_full_power() -> void:
	assert_float(ShotController.power_at(0.5, _config)).is_equal_approx(1.0, TOLERANCE)


func test_a_pull_beyond_the_max_power_distance_stays_at_full_power() -> void:
	assert_float(ShotController.power_at(3.0, _config)).is_equal_approx(1.0, TOLERANCE)


func test_an_exponent_above_one_softens_the_middle_of_the_curve() -> void:
	_config.power_exponent = 2.0

	assert_float(ShotController.power_at(0.3, _config)).is_equal_approx(0.25, TOLERANCE)
	assert_float(ShotController.power_at(0.5, _config)).is_equal_approx(1.0, TOLERANCE)


func test_a_pull_is_armed_only_past_the_cancel_distance() -> void:
	assert_bool(ShotController.is_armed_at(0.05, _config)).is_false()
	assert_bool(ShotController.is_armed_at(0.1, _config)).is_false()
	assert_bool(ShotController.is_armed_at(0.11, _config)).is_true()


func test_a_max_power_distance_inside_the_cancel_distance_gives_full_power_once_armed() -> void:
	_config.max_power_distance = 0.05

	assert_float(ShotController.power_at(0.1, _config)).is_equal(0.0)
	assert_float(ShotController.power_at(0.11, _config)).is_equal(1.0)


func test_equal_distances_give_full_power_once_armed() -> void:
	_config.max_power_distance = 0.1

	assert_float(ShotController.power_at(0.1, _config)).is_equal(0.0)
	assert_float(ShotController.power_at(0.2, _config)).is_equal(1.0)


func test_full_power_shoots_at_the_maximum_speed_along_the_direction() -> void:
	var velocity: Vector3 = ShotController.launch_velocity(Vector3.LEFT, 1.0, _config)

	assert_vector(velocity).is_equal_approx(Vector3.LEFT * 4.0, _within())


func test_half_power_shoots_at_half_the_maximum_speed() -> void:
	var velocity: Vector3 = ShotController.launch_velocity(Vector3.BACK, 0.5, _config)

	assert_vector(velocity).is_equal_approx(Vector3.BACK * 2.0, _within())


func _within() -> Vector3:
	return Vector3(TOLERANCE, TOLERANCE, TOLERANCE)


func test_an_aim_works_everything_out_from_the_ball_the_pull_and_the_config() -> void:
	var aim := AimData.new()
	aim.config = _config
	aim.ball_position = Vector3(1.0, 0.5, 2.0)
	aim.pull = Vector3(0.3, 0.0, 0.0)

	assert_vector(aim.pointer_position).is_equal(Vector3(1.3, 0.5, 2.0))
	assert_vector(aim.direction).is_equal(Vector3.LEFT)
	assert_bool(aim.is_armed).is_true()
	assert_float(aim.power).is_equal_approx(0.5, TOLERANCE)
	assert_vector(aim.velocity).is_equal_approx(
		Vector3.LEFT * 2.0, Vector3(TOLERANCE, TOLERANCE, TOLERANCE)
	)


func test_an_aim_follows_its_pull_and_its_config() -> void:
	var aim := AimData.new()
	aim.config = _config
	aim.pull = Vector3(0.05, 0.0, 0.0)
	var was_armed: bool = aim.is_armed

	aim.pull = Vector3(0.5, 0.0, 0.0)
	_config.max_speed = 2.0

	assert_bool(was_armed).is_false()
	assert_bool(aim.is_armed).is_true()
	assert_float(aim.velocity.length()).is_equal_approx(2.0, TOLERANCE)
