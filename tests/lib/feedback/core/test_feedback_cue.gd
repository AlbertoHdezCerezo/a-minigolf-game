extends GdUnitTestSuite
## FeedbackCue: what happened, as the channels of a feedback event get it. ARC-18.


func test_the_cue_of_a_collision_is_at_its_point_off_its_surface_at_its_speed() -> void:
	var ball: Node3D = auto_free(Node3D.new())
	var wall: StaticBody3D = auto_free(StaticBody3D.new())
	var collision: Collision3D = Collision3D.new()
	collision.point = Vector3(1.0, 0.02, -2.0)
	collision.normal = Vector3.LEFT
	collision.speed = 2.5
	collision.collider = wall

	var feedback_cue: FeedbackCue = FeedbackCue.from_collision(ball, collision)

	assert_object(feedback_cue.subject).is_same(ball)
	assert_object(feedback_cue.other).is_same(wall)
	assert_vector(feedback_cue.point).is_equal(collision.point)
	assert_vector(feedback_cue.direction).is_equal(Vector3.LEFT)
	assert_float(feedback_cue.speed).is_equal(2.5)


func test_the_cue_of_a_launch_is_where_the_thing_is_the_way_and_as_fast_as_it_goes() -> void:
	var ball: Node3D = auto_free(Node3D.new())
	add_child(ball)
	ball.global_position = Vector3(1.0, 0.02, -2.0)

	var feedback_cue: FeedbackCue = FeedbackCue.from_launch(ball, Vector3.RIGHT * 4.0)

	assert_object(feedback_cue.subject).is_same(ball)
	assert_object(feedback_cue.other).is_null()
	assert_vector(feedback_cue.point).is_equal(ball.global_position)
	assert_vector(feedback_cue.direction).is_equal(Vector3.RIGHT)
	assert_float(feedback_cue.speed).is_equal(4.0)
