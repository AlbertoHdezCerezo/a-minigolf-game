extends GdUnitTestSuite
## Hole and water: a ball that falls into the water of the hole has fallen out of it and gets
## no occlusion cutout until a reset, which leaves no circle behind; and the water reflects the
## ball. FLOW-04, SCN-07.

const HOLE_SCENE: PackedScene = preload("res://scenes/core/play/hole/hole.tscn")
## Physics frames for a sensor to report a body put inside it.
const SENSOR_FRAMES: int = 3


func test_a_ball_in_the_water_of_the_hole_has_fallen_out() -> void:
	var hole: Hole = _open_pond()
	var falls: Array[bool] = []
	hole.ball_fell_out.connect(func() -> void: falls.append(true))

	await _put_the_ball_in_the_water(hole)

	assert_int(falls.size()).is_equal(1)


func test_the_cutout_is_off_with_the_ball_in_the_water() -> void:
	var hole: Hole = _open_pond()

	await _put_the_ball_in_the_water(hole)

	assert_bool(_cutout_of(hole).is_enabled).is_false()


func test_the_cutout_is_on_again_after_a_reset() -> void:
	var hole: Hole = _open_pond()
	await _put_the_ball_in_the_water(hole)

	hole.reset()

	assert_bool(_cutout_of(hole).is_enabled).is_true()


func test_an_open_circle_does_not_follow_the_ball_to_the_tee() -> void:
	var hole: Hole = _open_pond()
	var cutout: OcclusionCutout = _cutout_of(hole)
	# It opens at once, and would take long to close.
	cutout.config = OcclusionCutoutConfig.new()
	cutout.config.fade_time = 0.0
	cutout.probe.is_hidden = true
	cutout.config.fade_time = 10.0

	hole.reset()
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(cutout.parameters.radius).is_equal(0.0)


func test_the_water_of_the_hole_reflects_the_ball() -> void:
	var hole: Hole = _open_pond()

	var reflections: Node3D = hole.build.waters[0].get_node("%Reflections")
	var meshes: Array[Mesh] = []
	for reflection: MeshInstance3D in reflections.get_children():
		meshes.append(reflection.mesh)
	assert_array(meshes).contains([hole.ball.shown.mesh])


## A hole with one tile of water between its tee and its cup.
func _open_pond() -> Hole:
	var hole: Hole = auto_free(HOLE_SCENE.instantiate())
	add_child(hole)
	var pond := HoleData.new()
	pond.set_tile(0, Vector2i(0, 0), HoleTile.new(&"tee"))
	pond.set_tile(0, Vector2i(1, 0), HoleTile.new(&"water"))
	pond.set_tile(0, Vector2i(2, 0), HoleTile.new(&"cup"))
	hole.open_hole(pond)
	return hole


func _put_the_ball_in_the_water(hole: Hole) -> void:
	var water: Water = hole.build.waters[0]
	hole.ball.place_at(hole.build.to_global(Vector3(0.25, water.height(), 0.0)))
	for frame: int in SENSOR_FRAMES:
		await get_tree().physics_frame


func _cutout_of(hole: Hole) -> OcclusionCutout:
	return hole.get_node(^"HoleCutout/OcclusionCutout")
