extends GdUnitTestSuite
## TimeLimit: broken once the time passes the limit, also while the ball rolls. RULE-04.


func test_it_is_broken_once_the_time_passes_the_limit(
	seconds: float,
	is_broken: bool,
	_test_parameters := [[9.5, false], [10.0, false], [10.5, true]],
) -> void:
	var state := LevelGameState.new()
	state.ball_shot()
	state.tick(seconds)

	assert_bool(TimeLimit.new(10.0).is_broken(state)).is_equal(is_broken)
