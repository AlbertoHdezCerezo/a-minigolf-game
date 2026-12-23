extends GdUnitTestSuite
## Feedback: what its tree may hold. ARC-18.


func test_a_feedback_of_events_with_a_subject_is_no_error() -> void:
	var feedback: Feedback = _feedback()
	feedback.add_child(FeedbackEvent.new())

	await assert_error(func() -> void: add_child(feedback)).is_success()


func test_a_feedback_with_no_subject_is_an_error() -> void:
	var feedback: Feedback = auto_free(Feedback.new())

	await assert_error(func() -> void: add_child(feedback)).is_push_error(any_string())


func test_a_child_that_is_no_event_is_an_error() -> void:
	var feedback: Feedback = _feedback()
	feedback.add_child(Node3D.new())

	await assert_error(func() -> void: add_child(feedback)).is_push_error(any_string())


## A feedback of a thing of its own.
func _feedback() -> Feedback:
	var feedback: Feedback = auto_free(Feedback.new())
	feedback.subject = auto_free(Node3D.new())
	return feedback
