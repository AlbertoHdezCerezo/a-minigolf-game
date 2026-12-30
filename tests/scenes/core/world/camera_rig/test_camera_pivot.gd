extends GdUnitTestSuite
## CameraPivot: reset() goes to the first rest view; drag() turns the view as if the hole
## were turned by hand; release() settles on the nearest 90° view or, after a flick, on the
## next and never further; and the tilt and the rest views follow the config at once.
## SCN-02, SCN-04, DBG-01, ARC-06.

const TOLERANCE: float = 0.0001
const SCREEN: Vector2i = Vector2i(402, 874)
const FIRST_REST: float = PI / 4.0

var _pivot: CameraPivot
var _camera: Camera3D
var _config: CameraConfig


func before_test() -> void:
	_config = CameraConfig.new()
	_config.settle_time = 0.0
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = SCREEN
	add_child(screen)
	_pivot = auto_free(CameraPivot.new())
	# As under the CameraRig: an interpolated camera projects from where it was a tick ago.
	_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera = auto_free(Camera3D.new())
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.position.z = 5.0
	_pivot.add_child(_camera)
	screen.add_child(_pivot)
	_pivot.config = _config


# config


func test_a_pivot_given_its_config_looks_down_from_the_first_rest_view() -> void:
	assert_vector(-_camera.global_basis.z).is_equal_approx(
		Vector3(-0.5, -sqrt(0.5), -0.5), Vector3(TOLERANCE, TOLERANCE, TOLERANCE)
	)


func test_a_new_elevation_shows_at_once_and_keeps_the_turn() -> void:
	_pivot.drag(_pixels_for(30.0))

	_config.set_value(&"elevation_degrees", 90.0)

	assert_vector(-_camera.global_basis.z).is_equal_approx(
		Vector3.DOWN, Vector3(TOLERANCE, TOLERANCE, TOLERANCE)
	)
	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - deg_to_rad(30.0), TOLERANCE)


func test_a_new_first_rest_view_shows_at_once() -> void:
	_config.set_value(&"start_yaw_degrees", 30.0)

	assert_float(_pivot.rotation.y).is_equal_approx(deg_to_rad(30.0), TOLERANCE)


# reset()


func test_reset_goes_back_to_the_first_rest_view() -> void:
	_pivot.drag(_pixels_for(100.0))

	_pivot.reset()

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST, TOLERANCE)


func test_turning_back_goes_the_short_way_round_to_the_first_rest_view() -> void:
	_pivot.rotation.y = FIRST_REST + TAU * 0.75

	_pivot.turn_back()

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST + TAU, TOLERANCE)


func test_reset_drops_a_settle_under_way() -> void:
	_config.settle_time = 0.05
	_pivot.drag(_pixels_for(100.0))
	_pivot.release(0.0)

	_pivot.reset()

	await _let_pass(4.0 * _config.settle_time)
	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST, TOLERANCE)


# drag()


func test_drag_to_the_right_carries_the_near_side_to_the_right() -> void:
	var toward_camera: Vector3 = _camera.global_basis.z * Vector3(1.0, 0.0, 1.0)
	var near_point: Vector3 = toward_camera.normalized() * 0.5
	var before: float = _camera.unproject_position(near_point).x

	_pivot.drag(40.0)

	assert_float(_camera.unproject_position(near_point).x).is_greater(before)


func test_drag_across_the_whole_screen_turns_the_view_by_the_configured_angle() -> void:
	_config.turn_degrees_per_screen_width = 400.0

	_pivot.drag(float(SCREEN.x))

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - deg_to_rad(400.0), TOLERANCE)


func test_drag_takes_the_view_over_while_it_settles() -> void:
	_config.settle_time = 0.05
	_pivot.drag(_pixels_for(30.0))
	_pivot.release(0.0)

	_pivot.drag(_pixels_for(10.0))

	await _let_pass(4.0 * _config.settle_time)
	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - deg_to_rad(40.0), TOLERANCE)


# release()


func test_release_short_of_halfway_settles_back_on_the_rest_view() -> void:
	_pivot.drag(_pixels_for(30.0))

	_pivot.release(0.0)

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST, TOLERANCE)


func test_release_past_halfway_settles_on_the_next_rest_view() -> void:
	_pivot.drag(_pixels_for(50.0))

	_pivot.release(0.0)

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - PI / 2.0, TOLERANCE)


func test_release_with_a_quick_flick_carries_on_to_the_next_rest_view() -> void:
	_pivot.drag(_pixels_for(20.0))

	# 20° turned, and 0.15 s more at 200°/s carries the view past the halfway point.
	_pivot.release(_pixels_for(200.0))

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - PI / 2.0, TOLERANCE)


func test_release_with_a_very_fast_flick_stops_at_the_next_rest_view() -> void:
	_pivot.drag(_pixels_for(20.0))

	_pivot.release(_pixels_for(5000.0))

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - PI / 2.0, TOLERANCE)


func test_release_past_halfway_with_a_flick_goes_one_rest_view_further() -> void:
	_pivot.drag(_pixels_for(50.0))

	_pivot.release(_pixels_for(5000.0))

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - PI, TOLERANCE)


func test_release_with_a_flick_back_returns_to_the_rest_view_it_left() -> void:
	_pivot.drag(_pixels_for(50.0))

	_pivot.release(_pixels_for(-5000.0))

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST, TOLERANCE)


func test_release_eases_to_the_rest_view_over_the_settle_time() -> void:
	_config.settle_time = 0.05
	_pivot.drag(_pixels_for(30.0))

	_pivot.release(0.0)

	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST - deg_to_rad(30.0), TOLERANCE)
	await _let_pass(4.0 * _config.settle_time)
	assert_float(_pivot.rotation.y).is_equal_approx(FIRST_REST, TOLERANCE)


# nearest_rest_yaw()


func test_nearest_rest_yaw_is_the_closer_rest_view_on_each_side_of_halfway() -> void:
	var at_rest: float = CameraPivot.nearest_rest_yaw(deg_to_rad(135.0), FIRST_REST)
	var before: float = CameraPivot.nearest_rest_yaw(deg_to_rad(89.0), FIRST_REST)
	var after: float = CameraPivot.nearest_rest_yaw(deg_to_rad(91.0), FIRST_REST)

	assert_float(at_rest).is_equal_approx(deg_to_rad(135.0), TOLERANCE)
	assert_float(before).is_equal_approx(deg_to_rad(45.0), TOLERANCE)
	assert_float(after).is_equal_approx(deg_to_rad(135.0), TOLERANCE)


func test_nearest_rest_yaw_past_a_full_turn_keeps_the_turns_made() -> void:
	var forward: float = CameraPivot.nearest_rest_yaw(deg_to_rad(500.0), FIRST_REST)
	var backward: float = CameraPivot.nearest_rest_yaw(deg_to_rad(-500.0), FIRST_REST)

	assert_float(forward).is_equal_approx(deg_to_rad(495.0), TOLERANCE)
	assert_float(backward).is_equal_approx(deg_to_rad(-495.0), TOLERANCE)


func _pixels_for(degrees: float) -> float:
	return degrees / _config.turn_degrees_per_screen_width * SCREEN.x


## Lets [param seconds] of game time pass, counted in the frames the tree runs, so a settle
## is over however fast the frames come.
func _let_pass(seconds: float) -> void:
	var passed: float = 0.0
	while passed < seconds:
		await get_tree().process_frame
		passed += get_process_delta_time()
