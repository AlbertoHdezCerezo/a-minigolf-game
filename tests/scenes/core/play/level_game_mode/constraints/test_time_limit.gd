extends GdUnitTestSuite
## TimeLimit: broken once the time passes the limit, also while the ball rolls. It reads as the time
## left, and is close in the last seconds. RULE-04, RULE-07.


func test_it_is_broken_once_the_time_passes_the_limit(
	seconds: float,
	is_broken: bool,
	_test_parameters := [[9.5, false], [10.0, false], [10.5, true]],
) -> void:
	var state := LevelGameState.new()
	state.ball_shot()
	state.tick(seconds)

	assert_bool(TimeLimit.new(10.0).is_broken(state)).is_equal(is_broken)


func test_it_counts_down_and_is_close_in_the_last_seconds(
	seconds: float,
	text: String,
	is_close: bool,
	_test_parameters := [
		[0.0, "1:10", false],
		[10.5, "1:00", false],
		[61.5, "0:09", false],
		[62.0, "0:08", true],
		[70.5, "0:00", true]
	],
) -> void:
	var limit := TimeLimit.new(70.0)
	var state := LevelGameState.new()
	state.ball_shot()
	state.tick(seconds)

	assert_str(limit.text(state)).is_equal(text)
	assert_bool(limit.is_close(state)).is_equal(is_close)
