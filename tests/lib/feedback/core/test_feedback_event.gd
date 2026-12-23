extends GdUnitTestSuite
## FeedbackEvent: an event with two channels that only remember what they were made to play.
## ARC-18.

const FakeFeedbackChannel := preload("res://tests/lib/feedback/core/fake_feedback_channel.gd")

var _feedback_event: FeedbackEvent
var _first: FakeFeedbackChannel
var _second: FakeFeedbackChannel


func before_test() -> void:
	_feedback_event = auto_free(FeedbackEvent.new())
	_first = FakeFeedbackChannel.new()
	_second = FakeFeedbackChannel.new()
	_feedback_event.add_child(_first)
	_feedback_event.add_child(_second)
	add_child(_feedback_event)


func test_what_happened_reaches_every_channel_each_time_it_is_played() -> void:
	var feedback_cue: FeedbackCue = FeedbackCue.new()

	_feedback_event.play(feedback_cue)
	_feedback_event.play(feedback_cue)

	assert_array(_first.played).is_equal([feedback_cue, feedback_cue])
	assert_array(_second.played).is_equal([feedback_cue, feedback_cue])


func test_the_end_of_what_lasted_reaches_every_channel() -> void:
	_feedback_event.stop()

	assert_int(_first.stops).is_equal(1)
	assert_int(_second.stops).is_equal(1)


func test_a_child_that_is_no_channel_is_an_error() -> void:
	var feedback_event: FeedbackEvent = auto_free(FeedbackEvent.new())
	feedback_event.add_child(Node3D.new())

	await assert_error(func() -> void: add_child(feedback_event)).is_push_error(any_string())
