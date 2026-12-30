extends GdUnitTestSuite
## CameraRig: frame() shows the whole Tower Stair with no perspective, at every angle of its
## pivot and inside the safe area of the screen, config changes show at once, a double press
## and drag turns the view, zoomed in it centres on its subject and follows it, and zoomed
## back out it frames the whole hole. SCN-02, SCN-03, SCN-04, SCN-08, LVL-03, PLAT-07,
## DBG-01, ARC-06, ARC-11.

const RouterFixture := preload("res://tests/lib/drag_input/test_drag_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const RIG_SCENE: PackedScene = preload("res://scenes/core/world/camera_rig/camera_rig.tscn")
const HOLE: String = "res://resources/core/holes/tower_stair.json"
const TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TOLERANCE: float = 0.0001
const PIXEL: float = 0.01
## The iPhone Pro's screen in points, and what its Dynamic Island and home indicator leave.
const PHONE: Vector2i = Vector2i(402, 874)
const PHONE_SAFE: Rect2 = Rect2(0.0, 62.0, 402.0, 778.0)
## The widest screen shape the game adapts to, 16:9 upright.
const WIDE: Vector2i = Vector2i(450, 800)
## A turn small enough to stop between the rest views.
const TURN_STEP_DEGREES: float = 15.0
const FIRST_REST: float = PI / 4.0
const START: Vector2 = Vector2(150.0, 500.0)
## Comfortably inside the double-press time.
const QUICK: float = 0.05

var _screen: SubViewport
var _rig: CameraRig
var _pivot: CameraPivot
var _config: CameraConfig
var _bounds: AABB


func before_test() -> void:
	var parsed: Parsed = HoleData.store.load_from(HOLE)
	var hole: HoleData = parsed.value
	var build: HoleBuild = auto_free(TileHoleBuilder.new(TILES).bake(hole))
	_bounds = build.playing_bounds
	_config = CameraConfig.new()
	_config.settle_time = 0.0
	_config.zoom_smoothing_time = 0.0
	_screen = auto_free(SubViewport.new())
	_screen.size = PHONE
	add_child(_screen)
	_rig = auto_free(RIG_SCENE.instantiate())
	_rig.config = _config
	_screen.add_child(_rig)
	_pivot = _rig.get_node(^"%CameraPivot")
	_rig.frame(_bounds)


# frame()


func test_frame_shows_the_hole_with_no_perspective_from_45_degrees_above_between_two_sides(
) -> void:
	var forward: Vector3 = -_camera().global_basis.z

	assert_int(_camera().projection).is_equal(Camera3D.PROJECTION_ORTHOGONAL)
	assert_vector(forward).is_equal_approx(
		Vector3(-0.5, -sqrt(0.5), -0.5), Vector3(TOLERANCE, TOLERANCE, TOLERANCE)
	)


func test_frame_keeps_the_whole_hole_on_screen_at_every_angle_of_a_full_turn() -> void:
	_assert_hole_stays_inside(Rect2(Vector2.ZERO, Vector2(PHONE)))


func test_frame_keeps_the_whole_hole_on_a_16_9_screen_at_every_angle() -> void:
	_screen.size = WIDE

	_rig.frame(_bounds)

	_assert_hole_stays_inside(Rect2(Vector2.ZERO, Vector2(WIDE)))


func test_frame_keeps_the_hole_clear_of_the_dynamic_island_and_the_home_indicator() -> void:
	_rig.screen = DeviceScreen.new(PHONE, PHONE_SAFE)

	_rig.frame(_bounds)

	var center: Vector2 = _camera().unproject_position(_bounds.get_center())
	assert_vector(center).is_equal_approx(PHONE_SAFE.get_center(), Vector2(PIXEL, PIXEL))
	_assert_hole_stays_inside(PHONE_SAFE)


func test_frame_leaves_the_margin_free_around_the_hole() -> void:
	_config.frame_margin = 0.1

	_rig.frame(_bounds)

	var margin: Vector2 = 0.1 * Vector2(PHONE)
	_assert_hole_stays_inside(Rect2(margin, Vector2(PHONE) - 2.0 * margin))


func test_frame_moves_to_another_hole_and_back_to_the_first_rest_view() -> void:
	var other := AABB(Vector3(10.0, 2.0, -6.0), Vector3(1.0, 0.5, 3.0))
	_pivot.drag(_pixels_for(100.0))

	_rig.frame(other)

	assert_vector(_rig.global_position).is_equal_approx(
		other.get_center(), Vector3(TOLERANCE, TOLERANCE, TOLERANCE)
	)
	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST, TOLERANCE)


func test_the_hole_is_framed_again_when_the_screen_changes_shape() -> void:
	_screen.size = WIDE

	_assert_hole_stays_inside(Rect2(Vector2.ZERO, Vector2(WIDE)))


# config


func test_a_new_margin_shows_at_once() -> void:
	var size: float = _camera().size

	_config.set_value(&"frame_margin", 0.2)

	assert_float(_camera().size).is_greater(size)


func test_the_camera_sees_the_configured_depth_centred_on_the_hole() -> void:
	_config.set_value(&"view_depth", 10.0)

	var to_hole: float = _camera().global_position.distance_to(_bounds.get_center())
	assert_float(_camera().far).is_equal_approx(10.0, TOLERANCE)
	assert_float(to_hole).is_equal_approx(5.0, TOLERANCE)


# turning


func test_a_double_press_and_drag_turns_the_view_with_the_finger() -> void:
	var router: RouterFixture = _add_router()
	var touch := FakeTouchScreen.new(_screen)
	_double_press(router, touch)

	touch.drag(0, START + Vector2(_pixels_for(30.0), 0.0))

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - deg_to_rad(30.0), TOLERANCE)


func test_a_single_drag_never_turns_the_view() -> void:
	_add_router()
	var touch := FakeTouchScreen.new(_screen)
	touch.press(0, START)

	touch.drag(0, START + Vector2(_pixels_for(30.0), 0.0))

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST, TOLERANCE)


func test_a_quick_flick_carries_the_view_on_to_the_next_one_only() -> void:
	var router: RouterFixture = _add_router()
	var touch := FakeTouchScreen.new(_screen)
	_double_press(router, touch)

	for step: int in range(1, 4):
		router.time += 0.01
		touch.drag(0, START + Vector2(_pixels_for(10.0) * step, 0.0))
	touch.release(0)

	# 30° turned at 1000°/s: past halfway once carried on, and far past the view after.
	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - PI / 2.0, TOLERANCE)


func test_a_cancelled_turn_settles_on_the_nearest_view() -> void:
	var router: RouterFixture = _add_router()
	var touch := FakeTouchScreen.new(_screen)
	_double_press(router, touch)
	touch.drag(0, START + Vector2(_pixels_for(60.0), 0.0))

	router.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - PI / 2.0, TOLERANCE)


# zooming


func test_zooming_in_shows_the_hole_larger_until_the_zoom_is_reset() -> void:
	var size: float = _camera().size
	_rig.zoom_by(2.0)
	await _next_frame()
	var zoomed_size: float = _camera().size

	_rig.reset_zoom()
	await _next_frame()

	assert_float(zoomed_size).is_equal_approx(size / 2.0, TOLERANCE)
	assert_float(_camera().size).is_equal_approx(size, TOLERANCE)
	assert_vector(_pivot.position).is_equal(Vector3.ZERO)


func test_a_zoomed_view_keeps_its_subject_in_the_middle_wherever_it_goes() -> void:
	var ball: Node3D = _add_subject(_bounds.position + Vector3(0.3, 0.2, 0.4))
	_rig.zoom_by(2.0)
	for turn_degrees: float in [0.0, 90.0, 35.0]:
		_pivot.drag(_pixels_for(turn_degrees))

		ball.global_position += Vector3(0.4, 0.1, 0.2)
		await _next_frame()

		assert_vector(_camera().unproject_position(ball.global_position)).is_equal_approx(
			Vector2(PHONE) / 2.0, Vector2(PIXEL, PIXEL)
		)


func test_zoomed_on_a_corner_the_camera_still_sees_the_depth_of_the_whole_hole() -> void:
	_add_subject(_bounds.position)

	_rig.zoom_by(3.0)
	await _next_frame()

	var back: Vector3 = _camera().global_basis.z
	var to_middle: float = (_camera().global_position - _bounds.get_center()).dot(back)
	assert_float(to_middle).is_equal_approx(_config.view_depth / 2.0, TOLERANCE)


func test_a_settled_zoom_stops_at_the_closest_view_even_tuned_lower() -> void:
	var size: float = _camera().size

	_rig.zoom_by(100.0)
	_rig.settle_zoom()
	await _next_frame()
	var closest_size: float = _camera().size
	_config.set_value(&"zoom_max", 1.5)
	await _next_frame()

	assert_float(closest_size).is_equal_approx(size / 3.0, TOLERANCE)
	assert_float(_camera().size).is_equal_approx(size / 1.5, TOLERANCE)


func test_zoomed_back_out_the_whole_hole_is_framed_again() -> void:
	_add_subject(_bounds.position)
	_rig.zoom_by(3.0)
	await _next_frame()

	_rig.zoom_by(0.01)
	_rig.settle_zoom()
	await _next_frame()

	_assert_hole_stays_inside(Rect2(Vector2.ZERO, Vector2(PHONE)))


func test_it_tells_the_zoom_it_heads_for_between_its_ends() -> void:
	var told: Array[float] = []
	_rig.zoom_changed.connect(func(zoom: float) -> void: told.append(zoom))

	_rig.zoom_by(2.0)
	_rig.zoom_by(100.0)
	_rig.reset_zoom()

	assert_array(told).has_size(3)
	assert_float(told[0]).is_equal_approx(2.0, TOLERANCE)
	assert_float(told[1]).is_equal_approx(_config.zoom_max, TOLERANCE)
	assert_float(told[2]).is_equal_approx(1.0, TOLERANCE)


## Gives the rig something to centre on, standing [param at].
func _add_subject(at: Vector3) -> Node3D:
	var ball: Node3D = auto_free(Node3D.new())
	# Drawn where it stands: interpolated, it would lag for a physics tick or two, and the rig
	# centres on where its subject is drawn.
	ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_screen.add_child(ball)
	ball.global_position = at
	_rig.subject = ball
	return ball


func _camera() -> Camera3D:
	return _screen.get_camera_3d()


## Lets the rig take one step of its easing: with no smoothing time, the whole way.
func _next_frame() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _add_router() -> RouterFixture:
	var router: RouterFixture = auto_free(RouterFixture.new())
	router.config = InputConfig.new()
	_screen.add_child(router)
	Draggable.connect_all_in(_screen, router)
	return router


## Presses, lets go and presses again at START, quickly enough to make a double press.
func _double_press(router: RouterFixture, touch: FakeTouchScreen) -> void:
	touch.tap(0, START)
	router.time += QUICK
	touch.press(0, START)


func _pixels_for(degrees: float) -> float:
	return degrees / _config.turn_degrees_per_screen_width * _screen.size.x


## Turns the view through a full turn in small steps and asserts that, at each one, the eight
## corners of the hole's playing bounds are inside [param rect] of the screen and within the
## depth the camera sees.
func _assert_hole_stays_inside(rect: Rect2) -> void:
	var camera: Camera3D = _camera()
	for step: int in roundi(360.0 / TURN_STEP_DEGREES):
		for index: int in 8:
			var corner: Vector3 = _bounds.get_endpoint(index)
			var on_screen: Vector2 = camera.unproject_position(corner)
			assert_bool(rect.grow(PIXEL).has_point(on_screen)).is_true()
			assert_bool(camera.is_position_in_frustum(corner)).is_true()
		_pivot.drag(_pixels_for(TURN_STEP_DEGREES))
