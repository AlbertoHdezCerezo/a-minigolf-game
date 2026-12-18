extends GdUnitTestSuite
## ScreenProjection: a world point's place on the screen, and a screen point's place on a
## horizontal plane of the world, as a camera with no perspective sees them. SHOT-07, ARC-12.

const TOLERANCE: float = 0.001
const SCREEN: Vector2i = Vector2i(402, 874)

var _camera: Camera3D


func before_test() -> void:
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = SCREEN
	add_child(screen)
	_camera = auto_free(Camera3D.new())
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 5.0
	screen.add_child(_camera)
	_camera.look_at_from_position(Vector3(4.0, 6.0, 4.0), Vector3(0.0, 0.5, 0.0))


func test_world_to_screen_puts_the_point_the_camera_looks_at_in_the_middle() -> void:
	var on_screen: Vector2 = ScreenProjection.world_to_screen(_camera, Vector3(0.0, 0.5, 0.0))

	assert_vector(on_screen).is_equal_approx(Vector2(SCREEN) / 2.0, Vector2(0.01, 0.01))


func test_world_to_screen_puts_a_point_to_the_cameras_right_on_the_right() -> void:
	var point: Vector3 = Vector3(0.0, 0.5, 0.0) + _camera.global_basis.x

	var on_screen: Vector2 = ScreenProjection.world_to_screen(_camera, point)

	# One metre of the 5 the camera shows over 874 pixels of height.
	assert_float(on_screen.x).is_equal_approx(SCREEN.x / 2.0 + SCREEN.y / 5.0, 0.01)


func test_screen_to_world_lands_a_screen_point_on_the_plane_at_the_asked_height() -> void:
	var point := Vector3(0.7, 0.3, -0.4)
	var on_screen: Vector2 = ScreenProjection.world_to_screen(_camera, point)

	var landed: Vector3 = ScreenProjection.screen_to_world(_camera, on_screen, 0.3)

	assert_vector(landed).is_equal_approx(point, Vector3(TOLERANCE, TOLERANCE, TOLERANCE))


func test_screen_to_world_gives_the_point_on_the_camera_for_a_view_along_the_plane() -> void:
	_camera.look_at_from_position(Vector3(0.0, 1.0, 5.0), Vector3(0.0, 1.0, 0.0))

	var landed: Vector3 = ScreenProjection.screen_to_world(_camera, Vector2(SCREEN) / 2.0, 0.0)

	assert_vector(landed).is_equal_approx(
		_camera.project_ray_origin(Vector2(SCREEN) / 2.0), Vector3(TOLERANCE, TOLERANCE, TOLERANCE)
	)
