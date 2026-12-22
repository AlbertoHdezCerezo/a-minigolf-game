extends GdUnitTestSuite
## BallReadyPulseConfig: how big the pop and the echo are at points of the cue, asked of a
## fresh config. BALL-09, ART-03.

const TOLERANCE: float = 0.0001
const BALL_RADIUS: float = 0.02
## Points of the cue checked when looking for the pop's biggest and smallest size.
const SAMPLES: int = 200

var _config: BallReadyPulseConfig


func before_test() -> void:
	_config = BallReadyPulseConfig.new()
	_config.pop_size = 0.25
	_config.echo_start = 0.2
	_config.echo_reach = 3.0
	_config.echo_opacity = 0.5


func test_the_pop_starts_at_the_balls_own_size() -> void:
	assert_float(_config.pop_scale_at(0.0)).is_equal_approx(1.0, TOLERANCE)


func test_the_pop_swells_to_its_size_and_no_further() -> void:
	assert_float(_biggest_pop()).is_equal_approx(1.25, 0.001)


func test_the_pop_dips_under_the_balls_size_on_its_way_back() -> void:
	assert_float(_smallest_pop()).is_between(0.9, 0.999)


func test_the_pop_has_settled_by_the_end_of_the_cue() -> void:
	assert_float(_config.pop_scale_at(1.0)).is_equal_approx(1.0, TOLERANCE)


func test_a_slow_long_swing_still_ends_at_the_balls_own_size() -> void:
	_config.pop_damping = 1.0
	_config.pop_bounces = 0.75

	assert_float(_config.pop_scale_at(1.0)).is_equal_approx(1.0, TOLERANCE)


func test_a_pop_of_no_size_leaves_the_ball_as_it_is() -> void:
	_config.pop_size = 0.0

	assert_float(_biggest_pop()).is_equal_approx(1.0, TOLERANCE)


func test_there_is_no_echo_before_it_leaves_the_ball() -> void:
	assert_float(_config.echo_opacity_at(0.19)).is_equal_approx(0.0, TOLERANCE)


func test_the_echo_leaves_at_the_swollen_balls_size_as_solid_as_it_gets() -> void:
	assert_float(_config.echo_radius_at(0.2, BALL_RADIUS)).is_equal_approx(0.025, TOLERANCE)
	assert_float(_config.echo_opacity_at(0.2)).is_equal_approx(0.5, TOLERANCE)


func test_the_echo_grows_to_its_reach_and_fades_to_nothing() -> void:
	assert_float(_config.echo_radius_at(1.0, BALL_RADIUS)).is_equal_approx(0.06, TOLERANCE)
	assert_float(_config.echo_opacity_at(0.999)).is_less(0.001)
	assert_float(_config.echo_opacity_at(1.0)).is_equal_approx(0.0, TOLERANCE)


func test_the_echo_is_half_faded_half_way_through_its_life() -> void:
	assert_float(_config.echo_opacity_at(0.6)).is_equal_approx(0.25, TOLERANCE)


func test_the_echo_grows_fast_at_first_and_then_slows() -> void:
	var early: float = (
		_config.echo_radius_at(0.4, BALL_RADIUS) - _config.echo_radius_at(0.2, BALL_RADIUS)
	)
	var late: float = (
		_config.echo_radius_at(1.0, BALL_RADIUS) - _config.echo_radius_at(0.8, BALL_RADIUS)
	)

	assert_float(early).is_greater(late * 5.0)


func test_an_echo_that_reaches_less_than_the_pop_never_shrinks() -> void:
	_config.echo_reach = 1.0

	assert_float(_config.echo_radius_at(1.0, BALL_RADIUS)).is_equal_approx(0.025, TOLERANCE)


func _biggest_pop() -> float:
	var biggest: float = 0.0
	for sample: int in SAMPLES + 1:
		biggest = maxf(biggest, _config.pop_scale_at(float(sample) / SAMPLES))
	return biggest


func _smallest_pop() -> float:
	var smallest: float = INF
	for sample: int in SAMPLES + 1:
		smallest = minf(smallest, _config.pop_scale_at(float(sample) / SAMPLES))
	return smallest
