extends GdUnitTestSuite
## FeedbackSpeeds: which speeds get an answer, and how strong. ARC-18.

var _speeds: FeedbackSpeeds


func before_test() -> void:
	_speeds = FeedbackSpeeds.new()
	_speeds.min_speed = 1.0
	_speeds.full_speed = 3.0


func test_a_speed_is_played_from_the_minimum() -> void:
	assert_bool(_speeds.is_played_at(0.99)).is_false()
	assert_bool(_speeds.is_played_at(1.0)).is_true()


func test_the_strength_grows_evenly_from_the_minimum_to_the_full_speed() -> void:
	assert_float(_speeds.strength_at(0.5)).is_equal(0.0)
	assert_float(_speeds.strength_at(1.0)).is_equal(0.0)
	assert_float(_speeds.strength_at(2.0)).is_equal_approx(0.5, 0.0001)
	assert_float(_speeds.strength_at(3.0)).is_equal(1.0)
	assert_float(_speeds.strength_at(9.0)).is_equal(1.0)


func test_two_equal_speeds_make_every_answer_the_strongest() -> void:
	_speeds.full_speed = 1.0

	assert_float(_speeds.strength_at(1.0)).is_equal(1.0)
