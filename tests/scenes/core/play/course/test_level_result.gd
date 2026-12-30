extends GdUnitTestSuite
## LevelResult: it says the shots, the time and whether the level was completed. RULE-05.


func test_a_result_says_how_the_level_ended() -> void:
	var result := LevelResult.new(3, 12.5, true)

	assert_int(result.shots).is_equal(3)
	assert_float(result.seconds).is_equal_approx(12.5, 0.001)
	assert_bool(result.is_completed).is_true()
