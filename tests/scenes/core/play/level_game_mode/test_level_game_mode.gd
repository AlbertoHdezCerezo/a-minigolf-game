extends GdUnitTestSuite
## LevelGameMode: completed when every one of its rules is satisfied, it says which of its
## constraints are broken; a new one asks for holing out and has no limits. RULE-01, RULE-03,
## RULE-06.


func test_a_new_mode_is_completed_by_holing_out() -> void:
	var mode := LevelGameMode.new()

	assert_bool(mode.is_completed_by(_stopped_after_one_shot())).is_false()
	assert_bool(mode.is_completed_by(_holed_in_one())).is_true()


func test_a_new_mode_has_no_limits() -> void:
	assert_array(LevelGameMode.new().broken_constraints(_stopped_after_one_shot())).is_empty()


func test_one_rule_not_satisfied_keeps_it_from_being_completed() -> void:
	var mode := LevelGameMode.new()
	mode.rules = [HoleOutRule.new(), NeverRule.new()]

	assert_bool(mode.is_completed_by(_holed_in_one())).is_false()


func test_it_says_which_constraints_are_broken() -> void:
	var broken := ShotLimit.new(1)
	var mode := LevelGameMode.new()
	mode.constraints = [ShotLimit.new(2), broken, TimeLimit.new(60.0)]

	assert_array(mode.broken_constraints(_stopped_after_one_shot())).is_equal([broken])


func _stopped_after_one_shot() -> LevelGameState:
	var state := LevelGameState.new()
	state.ball_shot()
	state.ball_stopped()
	return state


func _holed_in_one() -> LevelGameState:
	var state := LevelGameState.new()
	state.ball_shot()
	state.ball_entered_cup()
	state.ball_stopped()
	return state


class NeverRule:
	extends GameRule

	func is_satisfied(_state: LevelGameState) -> bool:
		return false
