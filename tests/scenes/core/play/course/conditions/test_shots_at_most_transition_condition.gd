extends GdUnitTestSuite
## ShotsAtMostTransitionCondition: it holds up to its number of shots, and never for a failed
## level. CRS-02.


func test_it_holds_up_to_its_number_of_shots(
	shots: int, is_held: bool, _test_parameters := [[1, true], [3, true], [4, false]]
) -> void:
	var condition := ShotsAtMostTransitionCondition.new(3)

	assert_bool(condition.holds_for(LevelResult.new(shots, 30.0, true))).is_equal(is_held)


func test_it_does_not_hold_for_a_failed_level() -> void:
	var condition := ShotsAtMostTransitionCondition.new(3)

	assert_bool(condition.holds_for(LevelResult.new(2, 30.0, false))).is_false()
