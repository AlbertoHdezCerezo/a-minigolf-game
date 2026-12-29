extends GdUnitTestSuite
## HoleOutRule: only a holed ball satisfies it. RULE-02.


func test_a_ball_at_rest_in_the_cup_satisfies_it() -> void:
	var state := LevelGameState.new()
	state.ball_shot()
	state.ball_entered_cup()
	state.ball_stopped()

	assert_bool(HoleOutRule.new().is_satisfied(state)).is_true()


func test_a_ball_still_moving_in_the_cup_does_not_satisfy_it() -> void:
	var state := LevelGameState.new()
	state.ball_shot()
	state.ball_entered_cup()

	assert_bool(HoleOutRule.new().is_satisfied(state)).is_false()


func test_a_ball_at_rest_outside_the_cup_does_not_satisfy_it() -> void:
	var state := LevelGameState.new()
	state.ball_shot()
	state.ball_stopped()

	assert_bool(HoleOutRule.new().is_satisfied(state)).is_false()
