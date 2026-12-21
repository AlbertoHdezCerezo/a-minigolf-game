extends GdUnitTestSuite
## ShotMath: armed past the cancel distance, no power up to it, full power from the max-power
## distance on, a curve in between, and a velocity along the shot's direction. SHOT-01,
## SHOT-02, ARC-12.

const TOLERANCE: float = 0.0001

var _config: ShotConfig


func before_test() -> void:
	_config = ShotConfig.new()
	_config.cancel_distance = 0.1
	_config.max_power_distance = 0.5
	_config.power_exponent = 1.0
	_config.max_speed = 4.0


func test_a_pull_inside_the_cancel_distance_has_no_power() -> void:
	assert_float(ShotMath.power(0.05, _config)).is_equal(0.0)


func test_a_pull_at_the_cancel_distance_has_no_power() -> void:
	assert_float(ShotMath.power(0.1, _config)).is_equal(0.0)


func test_power_grows_evenly_between_the_two_distances() -> void:
	assert_float(ShotMath.power(0.2, _config)).is_equal_approx(0.25, TOLERANCE)
	assert_float(ShotMath.power(0.3, _config)).is_equal_approx(0.5, TOLERANCE)


func test_a_pull_at_the_max_power_distance_has_full_power() -> void:
	assert_float(ShotMath.power(0.5, _config)).is_equal_approx(1.0, TOLERANCE)


func test_a_pull_beyond_the_max_power_distance_stays_at_full_power() -> void:
	assert_float(ShotMath.power(3.0, _config)).is_equal_approx(1.0, TOLERANCE)


func test_an_exponent_above_one_softens_the_middle_of_the_curve() -> void:
	_config.power_exponent = 2.0

	assert_float(ShotMath.power(0.3, _config)).is_equal_approx(0.25, TOLERANCE)
	assert_float(ShotMath.power(0.5, _config)).is_equal_approx(1.0, TOLERANCE)


func test_a_pull_is_armed_only_past_the_cancel_distance() -> void:
	assert_bool(ShotMath.is_armed(0.05, _config)).is_false()
	assert_bool(ShotMath.is_armed(0.1, _config)).is_false()
	assert_bool(ShotMath.is_armed(0.11, _config)).is_true()


func test_a_max_power_distance_inside_the_cancel_distance_gives_full_power_once_armed() -> void:
	_config.max_power_distance = 0.05

	assert_float(ShotMath.power(0.1, _config)).is_equal(0.0)
	assert_float(ShotMath.power(0.11, _config)).is_equal(1.0)


func test_equal_distances_give_full_power_once_armed() -> void:
	_config.max_power_distance = 0.1

	assert_float(ShotMath.power(0.1, _config)).is_equal(0.0)
	assert_float(ShotMath.power(0.2, _config)).is_equal(1.0)


func test_full_power_shoots_at_the_maximum_speed_along_the_direction() -> void:
	var velocity: Vector3 = ShotMath.launch_velocity(Vector3.LEFT, 1.0, _config)

	assert_vector(velocity).is_equal_approx(Vector3.LEFT * 4.0, _within())


func test_half_power_shoots_at_half_the_maximum_speed() -> void:
	var velocity: Vector3 = ShotMath.launch_velocity(Vector3.BACK, 0.5, _config)

	assert_vector(velocity).is_equal_approx(Vector3.BACK * 2.0, _within())


func _within() -> Vector3:
	return Vector3(TOLERANCE, TOLERANCE, TOLERANCE)
