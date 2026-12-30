extends GdUnitTestSuite
## The ball's occlusion cutout: the ball's scene wires a probe and a cutout so the ball is
## always visible, and its own body never hides it; on a hole of tiles, the walls beside it do
## not hide it until they cover it, and a higher deck does. SCN-07, ARC-07.

const BALL_SCENE: PackedScene = preload("res://scenes/core/world/ball/ball.tscn")
const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const STEP: float = 0.0625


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


func test_the_ball_s_own_body_never_hides_it() -> void:
	var ball: Ball = _add_ball()
	var probe: OcclusionProbe = ball.get_node(^"OcclusionProbe")

	assert_int(probe.occluder_mask & ball.collision_layer).is_equal(0)


func test_the_border_walls_of_a_hole_are_walls_to_the_probe_and_its_ground_is_not() -> void:
	var probe: OcclusionProbe = _add_ball().get_node(^"OcclusionProbe")

	assert_int(probe.occluder_mask).is_equal(HoleBuild.GROUND_LAYER | HoleBuild.WALLS_LAYER)
	assert_int(probe.floor_mask).is_equal(HoleBuild.GROUND_LAYER)


func test_a_ball_beside_the_wall_of_its_own_ramp_is_in_view() -> void:
	var hole := HoleData.new()
	# It climbs to the south, towards the camera, with a wall on its east.
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"ramp_1", 1, GridSide.EAST))

	assert_bool(await _is_hidden_on(hole, Vector2(0.065, 0.0), STEP * 0.5, 45.0)).is_false()


func test_a_ball_covered_by_the_wall_of_a_deck_beside_its_ramp_is_hidden() -> void:
	var hole := HoleData.new()
	hole.add_layer(1)
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"ramp_1"))
	# The deck is lower than the top of the ball, and its wall is higher.
	hole.set_tile(1, Vector2i(0, 1), HoleTile.new(&"floor", 0, GridSide.NORTH))

	assert_bool(await _is_hidden_on(hole, Vector2(-0.044, 0.093), 0.021, 0.0)).is_true()


func test_a_ball_behind_a_higher_deck_is_hidden() -> void:
	var hole := HoleData.new()
	for layer: int in 4:
		hole.add_layer(1)
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"floor"))
	hole.set_tile(4, Vector2i(0, 1), HoleTile.new(&"floor"))

	assert_bool(await _is_hidden_on(hole, Vector2.ZERO, 0.0, 0.0)).is_true()


## Whether the ball is hidden on [param hole] at [param place] on the ground, where the floor
## is [param floor_height] high, from a camera 45 degrees up and [param yaw] degrees round.
func _is_hidden_on(hole: HoleData, place: Vector2, floor_height: float, yaw: float) -> bool:
	var build: HoleBuild = auto_free(TileHoleBuilder.new(LIBRARY).bake(hole))
	add_child(build)
	var camera: Camera3D = auto_free(Camera3D.new())
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	var towards: Vector3 = Vector3(0.0, 5.0, 5.0).rotated(Vector3.UP, deg_to_rad(yaw))
	camera.look_at_from_position(towards, Vector3.ZERO)
	camera.make_current()
	var ball: Ball = _add_ball()
	ball.freeze = true
	ball.global_position = Vector3(place.x, floor_height + ball.config.radius, place.y)
	for frame: int in 3:
		await get_tree().physics_frame
	var probe: OcclusionProbe = ball.get_node(^"OcclusionProbe")
	return probe.is_hidden


func _add_ball() -> Ball:
	var ball: Ball = auto_free(BALL_SCENE.instantiate())
	add_child(ball)
	return ball
