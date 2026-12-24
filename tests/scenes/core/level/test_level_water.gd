extends GdUnitTestSuite
## Level and water: a ball that falls into the water of the hole has fallen out of it, and
## the water reflects the ball.

const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")
const FIRST_TILES: String = "res://resources/core/levels/first_tiles.json"
## Physics frames for a sensor to report a body put inside it.
const SENSOR_FRAMES: int = 3


func test_a_ball_in_the_water_of_the_hole_has_fallen_out() -> void:
	var level: Level = LEVEL_SCENE.instantiate()
	level.level_path = FIRST_TILES
	add_child(level)
	auto_free(level)
	var falls: Array[bool] = []
	level.ball_fell_out.connect(func() -> void: falls.append(true))
	var pond := LevelData.new()
	pond.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	pond.set_tile(0, Vector2i(1, 0), LevelTile.new(&"water"))
	pond.set_tile(0, Vector2i(2, 0), LevelTile.new(&"cup"))
	level.open_level(pond)
	var water: Water = level.course.waters[0]

	level.ball.place_at(level.course.to_global(Vector3(0.25, water.height(), 0.0)))
	for frame: int in SENSOR_FRAMES:
		await get_tree().physics_frame

	assert_int(falls.size()).is_equal(1)


func test_the_water_of_the_hole_reflects_the_ball() -> void:
	var level: Level = LEVEL_SCENE.instantiate()
	level.level_path = FIRST_TILES
	add_child(level)
	auto_free(level)
	var pond := LevelData.new()
	pond.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	pond.set_tile(0, Vector2i(1, 0), LevelTile.new(&"water"))
	pond.set_tile(0, Vector2i(2, 0), LevelTile.new(&"cup"))

	level.open_level(pond)

	var reflections: Node3D = level.course.waters[0].get_node("%Reflections")
	var meshes: Array[Mesh] = []
	for reflection: MeshInstance3D in reflections.get_children():
		meshes.append(reflection.mesh)
	assert_array(meshes).contains([level.ball.shown.mesh])
