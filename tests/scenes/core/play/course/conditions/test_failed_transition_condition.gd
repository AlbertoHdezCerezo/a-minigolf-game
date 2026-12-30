extends GdUnitTestSuite
## FailedTransitionCondition: it holds for a failed level only. CRS-02.


func test_it_holds_for_a_failed_level_only() -> void:
	var condition := FailedTransitionCondition.new()

	assert_bool(condition.holds_for(LevelResult.new(5, 30.0, false))).is_true()
	assert_bool(condition.holds_for(LevelResult.new(5, 30.0, true))).is_false()
