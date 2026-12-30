extends GdUnitTestSuite
## CourseTransition: a way is open when all its conditions hold, and one with none is open
## after a completed level. CRS-02.


func test_a_way_without_conditions_is_open_after_a_completed_level_only() -> void:
	var way := CourseTransition.new(&"stair")

	assert_bool(way.is_open_after(LevelResult.new(9, 90.0, true))).is_true()
	assert_bool(way.is_open_after(LevelResult.new(1, 5.0, false))).is_false()


func test_a_way_is_open_only_when_all_its_conditions_hold(
	shots: int,
	seconds: float,
	is_open: bool,
	_test_parameters := [[3, 40.0, true], [4, 40.0, false], [3, 41.0, false], [4, 41.0, false]]
) -> void:
	var way := CourseTransition.new(
		&"stair", [ShotsAtMostTransitionCondition.new(3), TimeAtMostTransitionCondition.new(40.0)]
	)

	assert_bool(way.is_open_after(LevelResult.new(shots, seconds, true))).is_equal(is_open)
