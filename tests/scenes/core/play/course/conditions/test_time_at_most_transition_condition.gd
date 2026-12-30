extends GdUnitTestSuite
## TimeAtMostTransitionCondition: it holds up to its time, and never for a failed level. CRS-02.


func test_it_holds_up_to_its_time(
	seconds: float, is_held: bool, _test_parameters := [[5.0, true], [40.0, true], [40.5, false]]
) -> void:
	var condition := TimeAtMostTransitionCondition.new(40.0)

	assert_bool(condition.holds_for(LevelResult.new(3, seconds, true))).is_equal(is_held)


func test_it_does_not_hold_for_a_failed_level() -> void:
	var condition := TimeAtMostTransitionCondition.new(40.0)

	assert_bool(condition.holds_for(LevelResult.new(3, 10.0, false))).is_false()
