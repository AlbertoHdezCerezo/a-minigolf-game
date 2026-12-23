extends GdUnitTestSuite
## FeedbackChannel: a channel that only remembers what it was made to play, with and without
## speeds. ARC-18.

const FakeFeedbackChannel := preload("res://tests/lib/feedback/core/fake_feedback_channel.gd")

var _feedback_channel: FakeFeedbackChannel


func before_test() -> void:
	_feedback_channel = auto_free(FakeFeedbackChannel.new())


func test_without_speeds_every_cue_is_played_at_full_strength() -> void:
	_feedback_channel.play(_cue_at(0.0))

	assert_array(_feedback_channel.strengths).is_equal([1.0])


func test_a_cue_slower_than_the_speeds_is_not_played() -> void:
	_feedback_channel.speeds = _speeds(1.0, 3.0)

	_feedback_channel.play(_cue_at(0.99))

	assert_array(_feedback_channel.played).is_empty()


func test_a_cue_is_played_as_strong_as_it_is_fast_between_the_speeds() -> void:
	_feedback_channel.speeds = _speeds(1.0, 3.0)

	_feedback_channel.play(_cue_at(1.0))
	_feedback_channel.play(_cue_at(2.0))
	_feedback_channel.play(_cue_at(5.0))

	assert_array(_feedback_channel.strengths).is_equal([0.0, 0.5, 1.0])


func test_stopping_reaches_the_channels_own_ending() -> void:
	_feedback_channel.stop()

	assert_int(_feedback_channel.stops).is_equal(1)


func _cue_at(speed: float) -> FeedbackCue:
	var feedback_cue: FeedbackCue = FeedbackCue.new()
	feedback_cue.speed = speed
	return feedback_cue


func _speeds(min_speed: float, full_speed: float) -> FeedbackSpeeds:
	var speeds: FeedbackSpeeds = FeedbackSpeeds.new()
	speeds.min_speed = min_speed
	speeds.full_speed = full_speed
	return speeds
