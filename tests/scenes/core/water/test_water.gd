extends GdUnitTestSuite
## Water: it shows the mesh it was given, reflects the hole's meshes, says when the ball
## falls in and splashes there, and leaves anything else alone.

const BALL_SCENE: PackedScene = preload("res://scenes/core/ball/ball.tscn")
const TILE: float = 0.25
const HEIGHT: float = -0.03
const TOLERANCE: float = 0.0005
## Where the blocks of these waters go down to: further than the sensor does.
const UNDERSIDE: float = -1.0
## Long enough for a ball dropped just over the water to reach it.
const MAX_STEPS: int = 60

var _water: Water
var _falls: Array[Ball] = []


func before_test() -> void:
	var builder := LevelWaterBuilder.new(CourseGridData.new())
	builder.add(0, Vector2i.ZERO, UNDERSIDE)
	builder.add(0, Vector2i(1, 0), UNDERSIDE)
	_water = builder.waters([BoxMesh.new(), BoxMesh.new()])[0]
	add_child(_water)
	auto_free(_water)
	_falls = []
	_water.ball_fell_in.connect(func(ball: Ball) -> void: _falls.append(ball))


func test_the_bed_and_the_surface_show_the_mesh_of_the_water() -> void:
	var bed: MeshInstance3D = _water.get_node("%Bed")
	var surface: MeshInstance3D = _water.get_node("%Surface")

	assert_object(bed.mesh).is_same(_water.mesh)
	assert_object(surface.mesh).is_same(_water.mesh)


func test_its_height_is_the_height_of_its_mesh() -> void:
	assert_float(_water.height()).is_equal_approx(HEIGHT, TOLERANCE)


func test_each_mesh_of_the_hole_is_drawn_again_as_a_reflection() -> void:
	var reflections: Node3D = _water.get_node("%Reflections")

	assert_int(reflections.get_child_count()).is_equal(2)
	var first: MeshInstance3D = reflections.get_child(0)
	var material: ShaderMaterial = first.material_override
	assert_object(first.mesh).is_same(_water.reflected[0])
	assert_float(material.get_shader_parameter(&"water_height")).is_equal_approx(HEIGHT, TOLERANCE)
	assert_object(material.get_shader_parameter(&"cells")).is_same(_water.cells)


func test_a_thing_it_is_told_to_reflect_is_drawn_again_where_it_is() -> void:
	var reflections: Node3D = _water.get_node("%Reflections")
	var thing := MeshInstance3D.new()
	thing.mesh = SphereMesh.new()
	add_child(thing)
	auto_free(thing)
	thing.position = Vector3(TILE * 0.5, 0.1, 0.02)

	_water.reflect(thing)
	thing.position.x = TILE
	await get_tree().process_frame

	assert_int(reflections.get_child_count()).is_equal(3)
	var reflection: MeshInstance3D = reflections.get_child(2)
	var moved: Vector3 = reflection.get_instance_shader_parameter(&"moved")
	assert_object(reflection.mesh).is_same(thing.mesh)
	assert_vector(moved).is_equal_approx(Vector3(TILE, 0.1, 0.02), Vector3.ONE * TOLERANCE)


func test_the_sensor_has_a_shape_for_each_of_its_boxes() -> void:
	var sensor: Area3D = _water.get_node("%Sensor")

	assert_int(sensor.get_child_count()).is_equal(_water.sensor_boxes.size())


func test_a_ball_that_drops_into_the_water_is_reported() -> void:
	var ball: Ball = _drop_a_ball(Vector3(TILE * 0.5, 0.05, 0.0))

	await _until_it_falls_in()

	assert_array(_falls).contains_exactly([ball])


func test_the_water_splashes_where_the_ball_fell_in() -> void:
	_drop_a_ball(Vector3(TILE * 0.5, 0.05, 0.02))

	await _until_it_falls_in()

	var splash: Vector4 = _splash_on_the_surface()
	assert_float(splash.x).is_equal_approx(TILE * 0.5, TOLERANCE)
	assert_float(splash.y).is_equal_approx(0.02, TOLERANCE)
	assert_float(splash.z).is_greater_equal(0.0)


func test_the_ball_that_fell_in_is_seen_sinking() -> void:
	var ball: Ball = _drop_a_ball(Vector3(TILE * 0.5, 0.05, 0.02))
	var surface: MeshInstance3D = _water.get_node("%Surface")

	await _until_it_falls_in()

	var radius: float = surface.get_instance_shader_parameter(&"sunk_radius")
	assert_float(radius).is_equal_approx(ball.config.radius, TOLERANCE)


func test_what_sinks_dives_on_the_way_it_was_moving() -> void:
	var surface: MeshInstance3D = _water.get_node("%Surface")
	var velocity := Vector3(1.0, -2.0, 0.5)

	_water.sink_at(Vector3.ZERO, 0.02, velocity)

	var dives: Vector3 = surface.get_instance_shader_parameter(&"sunk_velocity")
	var strength: float = _splash_on_the_surface().w
	assert_vector(dives).is_equal_approx(velocity, Vector3.ONE * TOLERANCE)
	assert_float(strength).is_equal_approx(_water.splash_strength(velocity.length()), TOLERANCE)


func test_a_splash_alone_shows_nothing_sinking() -> void:
	var surface: MeshInstance3D = _water.get_node("%Surface")
	_water.sink_at(Vector3.ZERO, 0.02, Vector3.DOWN)

	_water.splash_at(Vector3.ZERO)

	var radius: float = surface.get_instance_shader_parameter(&"sunk_radius")
	assert_float(radius).is_equal(0.0)


func test_a_splash_is_as_strong_as_the_thing_is_fast() -> void:
	var full: float = _water.full_splash_speed

	assert_float(_water.splash_strength(full)).is_equal_approx(1.0, TOLERANCE)
	assert_float(_water.splash_strength(full * 1.5)).is_equal_approx(1.5, TOLERANCE)


func test_a_splash_is_never_weaker_or_stronger_than_its_limits() -> void:
	assert_float(_water.splash_strength(0.0)).is_equal_approx(_water.min_splash_strength, TOLERANCE)
	assert_float(_water.splash_strength(100.0)).is_equal_approx(
		_water.max_splash_strength, TOLERANCE
	)


func test_a_splash_leans_the_way_the_thing_moves_over_the_water() -> void:
	var full: float = _water.full_lean_speed

	assert_vector(_water.splash_heading(Vector3(full * 0.5, -3.0, 0.0))).is_equal_approx(
		Vector2(0.5, 0.0), Vector2.ONE * TOLERANCE
	)
	assert_vector(_water.splash_heading(Vector3(0.0, -3.0, full * 4.0))).is_equal_approx(
		Vector2(0.0, 1.0), Vector2.ONE * TOLERANCE
	)
	assert_vector(_water.splash_heading(Vector3.DOWN)).is_equal_approx(
		Vector2.ZERO, Vector2.ONE * TOLERANCE
	)


func test_a_ball_beside_the_water_is_not_in_it() -> void:
	_drop_a_ball(Vector3(-TILE, 0.05, 0.0))

	for step: int in MAX_STEPS:
		await get_tree().physics_frame

	assert_array(_falls).is_empty()


func test_no_splash_shows_before_anything_falls_in() -> void:
	assert_float(_splash_on_the_surface().z).is_less(0.0)


func _drop_a_ball(place: Vector3) -> Ball:
	var ball: Ball = BALL_SCENE.instantiate()
	add_child(ball)
	auto_free(ball)
	ball.place_at(place)
	return ball


func _until_it_falls_in() -> void:
	for step: int in MAX_STEPS:
		if not _falls.is_empty():
			return
		await get_tree().physics_frame


## The splash the surface draws: where (x, z), how old (under 0 for none) and how strong.
func _splash_on_the_surface() -> Vector4:
	var surface: MeshInstance3D = _water.get_node("%Surface")
	var splash: Vector4 = surface.get_instance_shader_parameter(&"splash")
	return splash
