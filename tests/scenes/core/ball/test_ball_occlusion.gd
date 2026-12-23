extends GdUnitTestSuite
## The ball's occlusion cutout: the ball's scene wires a probe and a cutout so the ball is
## always visible, and its own body never hides it. SCN-07, ARC-07.

const BALL_SCENE: PackedScene = preload("res://scenes/core/ball/ball.tscn")


func test_the_cutout_opens_on_the_word_of_the_ball_s_probe() -> void:
	var ball: Ball = _add_ball()
	var cutout: OcclusionCutout = ball.get_node(^"OcclusionCutout")

	assert_object(cutout.probe).is_same(ball.get_node(^"OcclusionProbe"))
	assert_object(cutout.config).is_not_null()


func test_the_probe_measures_the_ball_it_must_keep_visible() -> void:
	var ball: Ball = _add_ball()
	var probe: OcclusionProbe = ball.get_node(^"OcclusionProbe")

	ball.config.set_value(&"radius", 0.03)

	assert_float(probe.get_target_radius()).is_equal_approx(0.03, 0.0001)


func test_the_ball_is_told_what_can_hide_it() -> void:
	var ball: Ball = _add_ball()
	var probe: GridOcclusionProbe = ball.get_node(^"OcclusionProbe")
	assert_object(probe.grid).is_null()
	var grid := OcclusionGrid.new(0.25)
	var course: Node3D = auto_free(Node3D.new())

	ball.set_occluders(grid, course)

	assert_object(probe.grid).is_same(grid)
	assert_object(probe.grid_space).is_same(course)


func test_the_ball_s_own_body_never_hides_it() -> void:
	var ball: Ball = _add_ball()
	var probe: OcclusionProbe = ball.get_node(^"OcclusionProbe")

	assert_int(probe.occluder_mask & ball.collision_layer).is_equal(0)


func _add_ball() -> Ball:
	var ball: Ball = auto_free(BALL_SCENE.instantiate())
	add_child(ball)
	return ball
