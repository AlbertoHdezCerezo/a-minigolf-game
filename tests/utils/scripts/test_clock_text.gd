extends GdUnitTestSuite
## ClockText: a time as minutes and seconds. FLOW-05, HUD-01.


func test_seconds_are_written_as_minutes_and_seconds() -> void:
	assert_str(ClockText.of(67)).is_equal("1:07")
	assert_str(ClockText.of(600)).is_equal("10:00")


func test_less_than_a_minute_is_written_with_a_zero_minute() -> void:
	assert_str(ClockText.of(0)).is_equal("0:00")
	assert_str(ClockText.of(5)).is_equal("0:05")
