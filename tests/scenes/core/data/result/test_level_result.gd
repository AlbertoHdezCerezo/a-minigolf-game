extends GdUnitTestSuite
## LevelResult: it says the shots, the time, whether the level was completed and what it was worth,
## and carries its replay, which records and the run of a course leave out. RULE-05, RULE-09,
## ARC-41.


func test_a_result_says_how_the_level_ended() -> void:
	var result := LevelResult.new(3, 12.5, true, 1160)

	assert_int(result.shots).is_equal(3)
	assert_float(result.seconds).is_equal_approx(12.5, 0.001)
	assert_bool(result.is_completed).is_true()
	assert_int(result.score).is_equal(1160)


func test_the_same_result_without_its_replay_is_another_one() -> void:
	var result := LevelResult.new(3, 12.5, true, 1160)
	result.replay = LevelReplay.new("abc")

	var kept: LevelResult = result.without_replay()

	assert_object(kept.replay).is_null()
	assert_int(kept.shots).is_equal(3)
	assert_float(kept.seconds).is_equal_approx(12.5, 0.001)
	assert_bool(kept.is_completed).is_true()
	assert_int(kept.score).is_equal(1160)
	assert_object(result.replay).is_not_null()
