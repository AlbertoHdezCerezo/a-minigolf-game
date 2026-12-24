extends GdUnitTestSuite
## Water's mirror: its picture is what the surface shows, it sees as the camera of the game
## does, and it holds the hole's meshes drawn again as reflections and what sank.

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


func test_the_surface_shows_the_picture_of_the_mirror() -> void:
	var surface: MeshInstance3D = _water.get_node("%Surface")
	var mirror: SubViewport = _water.get_node("%Mirror")
	var material: ShaderMaterial = surface.material_override
	var shown: ViewportTexture = material.get_shader_parameter(&"mirror")

	assert_object(shown).is_not_null()
	assert_vector(Vector2(shown.get_size())).is_equal(Vector2(mirror.size))


func test_the_mirror_is_a_share_of_the_size_of_the_screen() -> void:
	var mirror: SubViewport = _water.get_node("%Mirror")
	var screen: Vector2 = _water.get_viewport().get_texture().get_size()

	assert_vector(Vector2(mirror.size)).is_equal((screen * _water.mirror_scale).ceil())


func test_the_mirror_sees_as_the_camera_of_the_game_does() -> void:
	var mirror_camera: Camera3D = _water.get_node("%MirrorCamera")
	var camera := Camera3D.new()
	add_child(camera)
	auto_free(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.0
	camera.position = Vector3(1.0, 2.0, 3.0)
	camera.h_offset = 0.5
	camera.v_offset = 0.25
	camera.make_current()

	await get_tree().process_frame
	await get_tree().process_frame

	assert_vector(mirror_camera.global_position).is_equal_approx(
		camera.global_position, Vector3.ONE * TOLERANCE
	)
	assert_int(mirror_camera.projection).is_equal(Camera3D.PROJECTION_ORTHOGONAL)
	assert_float(mirror_camera.size).is_equal_approx(3.0, TOLERANCE)
	assert_float(mirror_camera.h_offset).is_equal_approx(0.5, TOLERANCE)
	assert_float(mirror_camera.v_offset).is_equal_approx(0.25, TOLERANCE)


func test_a_thing_that_leaves_is_no_longer_reflected() -> void:
	var reflections: Node3D = _water.get_node("%Reflections")
	var thing := MeshInstance3D.new()
	thing.mesh = SphereMesh.new()
	add_child(thing)
	_water.reflect(thing)

	thing.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	assert_int(reflections.get_child_count()).is_equal(2)


func test_a_thing_reflected_twice_has_one_reflection() -> void:
	var reflections: Node3D = _water.get_node("%Reflections")
	var thing := MeshInstance3D.new()
	thing.mesh = SphereMesh.new()
	add_child(thing)
	auto_free(thing)

	_water.reflect(thing)
	_water.reflect(thing)

	assert_int(reflections.get_child_count()).is_equal(3)


func test_a_reflection_hides_with_its_thing() -> void:
	var reflections: Node3D = _water.get_node("%Reflections")
	var thing := MeshInstance3D.new()
	thing.mesh = SphereMesh.new()
	add_child(thing)
	auto_free(thing)
	_water.reflect(thing)

	thing.visible = false
	await get_tree().process_frame

	assert_bool((reflections.get_child(2) as MeshInstance3D).visible).is_false()


func test_a_water_without_its_sensor_still_shows() -> void:
	var builder := LevelWaterBuilder.new(CourseGridData.new())
	builder.add(0, Vector2i.ZERO, UNDERSIDE)
	var water: Water = builder.waters([])[0]
	water.get_node("%Sensor").free()

	add_child(water)
	auto_free(water)

	var surface: MeshInstance3D = water.get_node("%Surface")
	assert_object(surface.mesh).is_same(water.mesh)


func test_each_mesh_of_the_hole_is_drawn_again_as_a_reflection() -> void:
	var reflections: Node3D = _water.get_node("%Reflections")

	assert_int(reflections.get_child_count()).is_equal(2)
	var first: MeshInstance3D = reflections.get_child(0)
	var turned_at: float = first.get_instance_shader_parameter(&"water_height")
	assert_object(first.mesh).is_same(_water.reflected[0])
	assert_float(turned_at).is_equal_approx(HEIGHT, TOLERANCE)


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


func test_the_ball_that_fell_in_is_seen_sinking() -> void:
	var ball: Ball = _drop_a_ball(Vector3(TILE * 0.5, 0.05, 0.02))
	var sunk: MeshInstance3D = _water.get_node("%Sunk")

	await _until_it_falls_in()

	var radius: float = sunk.get_instance_shader_parameter(&"size")
	assert_bool(sunk.visible).is_true()
	assert_float(radius).is_equal_approx(ball.config.radius, TOLERANCE)


func test_what_sinks_dives_on_the_way_it_was_moving() -> void:
	var sunk: MeshInstance3D = _water.get_node("%Sunk")

	_water.sink_at(Vector3(0.0, HEIGHT, 0.0), 0.02, Vector3(1.0, -1.0, 0.0))
	await get_tree().process_frame
	await get_tree().process_frame

	var place: Vector3 = sunk.get_instance_shader_parameter(&"moved")
	assert_float(place.x).is_greater(0.0)
	assert_float(place.y).is_less(HEIGHT)
	assert_float(place.z).is_equal_approx(0.0, TOLERANCE)


func test_what_sinks_slides_further_than_it_dives() -> void:
	var sunk: MeshInstance3D = _water.get_node("%Sunk")
	_water.sink_speed = 0.0

	_water.sink_at(Vector3(0.0, HEIGHT, 0.0), 0.02, Vector3(1.0, -1.0, 0.0))
	for frame: int in 10:
		await get_tree().process_frame

	var place: Vector3 = sunk.get_instance_shader_parameter(&"moved")
	assert_float(place.x).is_greater(HEIGHT - place.y)


func test_what_sinks_is_gone_when_it_is_too_deep_to_be_seen() -> void:
	var sunk: MeshInstance3D = _water.get_node("%Sunk")

	_water.sink_at(Vector3(0.0, HEIGHT - 10.0, 0.0), 0.02, Vector3.DOWN)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(sunk.visible).is_false()


func test_a_splash_alone_shows_nothing_sinking() -> void:
	var sunk: MeshInstance3D = _water.get_node("%Sunk")
	_water.sink_at(Vector3.ZERO, 0.02, Vector3.DOWN)

	_water.splash_at(Vector3.ZERO)

	assert_bool(sunk.visible).is_false()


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
