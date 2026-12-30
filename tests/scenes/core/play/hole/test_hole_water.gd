extends GdUnitTestSuite
## Hole and water: a ball that falls into the water of the hole has fallen out of it, and
## the water reflects the ball.

const HOLE_SCENE: PackedScene = preload("res://scenes/core/play/hole/hole.tscn")
## Physics frames for a sensor to report a body put inside it.
const SENSOR_FRAMES: int = 3


func test_a_ball_in_the_water_of_the_hole_has_fallen_out() -> void:
	var hole: Hole = HOLE_SCENE.instantiate()
	add_child(hole)
	auto_free(hole)
	var falls: Array[bool] = []
	hole.ball_fell_out.connect(func() -> void: falls.append(true))
	var pond := HoleData.new()
	pond.set_tile(0, Vector2i(0, 0), HoleTile.new(&"tee"))
	pond.set_tile(0, Vector2i(1, 0), HoleTile.new(&"water"))
	pond.set_tile(0, Vector2i(2, 0), HoleTile.new(&"cup"))
	hole.open_hole(pond)
	var water: Water = hole.build.waters[0]

	hole.ball.place_at(hole.build.to_global(Vector3(0.25, water.height(), 0.0)))
	for frame: int in SENSOR_FRAMES:
		await get_tree().physics_frame

	assert_int(falls.size()).is_equal(1)


func test_the_water_of_the_hole_reflects_the_ball() -> void:
	var hole: Hole = HOLE_SCENE.instantiate()
	add_child(hole)
	auto_free(hole)
	var pond := HoleData.new()
	pond.set_tile(0, Vector2i(0, 0), HoleTile.new(&"tee"))
	pond.set_tile(0, Vector2i(1, 0), HoleTile.new(&"water"))
	pond.set_tile(0, Vector2i(2, 0), HoleTile.new(&"cup"))

	hole.open_hole(pond)

	var reflections: Node3D = hole.build.waters[0].get_node("%Reflections")
	var meshes: Array[Mesh] = []
	for reflection: MeshInstance3D in reflections.get_children():
		meshes.append(reflection.mesh)
	assert_array(meshes).contains([hole.ball.shown.mesh])
