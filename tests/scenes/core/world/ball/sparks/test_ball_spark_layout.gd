extends GdUnitTestSuite
## BallSparkLayout: fans made from a fresh config with a seeded randomness, checked by how many
## drops they have and where those go. BALL-07.

const SOFT_SPARKS: int = 2
const HARD_SPARKS: int = 6

var _config: BallBounceParticlesConfig
var _random: RandomNumberGenerator


func before_test() -> void:
	_config = BallBounceParticlesConfig.new()
	_config.amount_soft = SOFT_SPARKS
	_config.amount_hard = HARD_SPARKS
	_random = RandomNumberGenerator.new()
	_random.seed = 7


func test_a_stronger_burst_has_more_drops() -> void:
	assert_int(_fan(0.0).size()).is_equal(SOFT_SPARKS)
	assert_int(_fan(0.5).size()).is_between(SOFT_SPARKS + 1, HARD_SPARKS - 1)
	assert_int(_fan(1.0).size()).is_equal(HARD_SPARKS)


func test_a_burst_never_has_more_drops_than_it_can_show() -> void:
	_config.amount_hard = BallSparkLayout.MAX_SPARKS * 2

	assert_int(_fan(1.0).size()).is_equal(BallSparkLayout.MAX_SPARKS)


func test_each_drop_knows_its_place_in_the_burst() -> void:
	var fan: Array[BallSparkLayout] = _fan(1.0)

	for index: int in fan.size():
		assert_int(fan[index].spark_index).is_equal(index)
		assert_int(fan[index].spark_count).is_equal(HARD_SPARKS)
		assert_float(fan[index].burst_strength).is_equal(1.0)


func test_the_drops_fan_out_across_the_spread_in_order() -> void:
	var fan: Array[BallSparkLayout] = _fan(1.0)
	var half_spread: float = deg_to_rad(_config.spread_degrees) * 0.5 + BallSparkLayout.ANGLE_JITTER

	for index: int in fan.size():
		assert_float(fan[index].fan_angle).is_between(-half_spread, half_spread)
		if index > 0:
			assert_float(fan[index].fan_angle).is_greater(fan[index - 1].fan_angle)


func test_a_lone_drop_goes_up_the_middle_of_the_fan() -> void:
	_config.amount_soft = 1

	var lone: BallSparkLayout = _fan(0.0)[0]

	assert_float(absf(lone.fan_angle)).is_less_equal(BallSparkLayout.ANGLE_JITTER)


func test_drops_are_longer_and_fly_further_in_a_stronger_burst() -> void:
	_config.distance_randomness = 0.0
	_config.size_min_share = 1.0

	var soft: BallSparkLayout = _fan(0.0)[0]
	var hard: BallSparkLayout = _fan(1.0)[0]

	assert_float(hard.travel).is_equal_approx(_config.distance, 0.0001)
	assert_float(hard.length).is_equal_approx(_config.size, 0.0001)
	assert_float(soft.travel).is_less(hard.travel)
	assert_float(soft.length).is_less(hard.length)


func test_a_drop_starts_with_its_tail_on_the_start_distance() -> void:
	_config.distance_randomness = 0.0

	var drop: BallSparkLayout = _fan(1.0)[0]

	var tail: float = drop.start_offset - drop.length * 0.5
	assert_float(tail).is_equal_approx(_config.start_distance, 0.0001)


func test_a_drops_way_bends_no_more_than_the_config_allows() -> void:
	var most: float = deg_to_rad(_config.curve_degrees)

	for drop: BallSparkLayout in _fan(1.0):
		assert_float(drop.curve).is_between(-most, most)


func test_the_same_seed_lays_out_the_same_fan() -> void:
	var first: Array[BallSparkLayout] = _fan(1.0)
	_random.seed = 7
	var second: Array[BallSparkLayout] = _fan(1.0)

	for index: int in first.size():
		assert_float(second[index].fan_angle).is_equal(first[index].fan_angle)
		assert_float(second[index].travel).is_equal(first[index].travel)


func _fan(burst_strength: float) -> Array[BallSparkLayout]:
	return BallSparkLayout.from_config(_config, burst_strength, _random)
