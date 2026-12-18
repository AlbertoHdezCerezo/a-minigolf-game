extends GdUnitTestSuite
## CameraFrameSettings: the camera size and offset that fit a box inside the safe area of a
## screen at every angle of a full turn, and putting them on a camera.
## SCN-03, SCN-04, LVL-03, PLAT-07.

const TOLERANCE: float = 0.0001
const ELEVATION: float = PI / 4.0
## A box 2 m wide, 1 m high and 4 m deep, away from the origin. Turning, it is as wide as
## its floor's diagonal.
const BOX: AABB = AABB(Vector3(3.0, 1.0, -2.0), Vector3(2.0, 1.0, 4.0))
const BOX_DIAGONAL: float = 4.472136
## A thin tower, 4 m high: its height is what limits the fit on a phone.
const TOWER: AABB = AABB(Vector3.ZERO, Vector3(0.5, 4.0, 0.5))
const TOWER_HEIGHT_ON_SCREEN: float = 3.328427
## The iPhone Pro's screen in points, and what its Dynamic Island and home indicator leave.
const PHONE: Vector2 = Vector2(402.0, 874.0)
const PHONE_SAFE: Rect2 = Rect2(0.0, 62.0, 402.0, 778.0)
## The widest screen shape the game adapts to, 16:9 upright.
const WIDE: Vector2 = Vector2(450.0, 800.0)


func test_a_box_wider_than_the_screen_shape_is_fitted_to_the_screens_width() -> void:
	var settings: CameraFrameSettings = _fit(BOX, _whole(PHONE))

	assert_float(settings.size).is_equal_approx(BOX_DIAGONAL * PHONE.y / PHONE.x, TOLERANCE)


func test_a_box_taller_than_the_screen_shape_is_fitted_to_the_screens_height() -> void:
	var settings: CameraFrameSettings = _fit(TOWER, _whole(PHONE))

	assert_float(settings.size).is_equal_approx(TOWER_HEIGHT_ON_SCREEN, TOLERANCE)


func test_a_box_seen_from_straight_above_needs_only_its_floors_diagonal() -> void:
	var square := DeviceScreen.new(Vector2(500.0, 500.0), Rect2(0.0, 0.0, 500.0, 500.0))

	var settings: CameraFrameSettings = CameraFrameSettings.to_fit_bounds(
		BOX, PI / 2.0, square, 0.0
	)

	assert_float(settings.size).is_equal_approx(BOX_DIAGONAL, TOLERANCE)


func test_where_the_box_stands_does_not_change_the_settings() -> void:
	var moved := AABB(BOX.position + Vector3(10.0, -5.0, 7.0), BOX.size)

	var settings: CameraFrameSettings = _fit(moved, _whole(PHONE))

	assert_float(settings.size).is_equal_approx(_fit(BOX, _whole(PHONE)).size, TOLERANCE)


func test_a_wider_screen_shows_less_height_for_the_same_box() -> void:
	var settings: CameraFrameSettings = _fit(BOX, _whole(WIDE))

	assert_float(settings.size).is_equal_approx(BOX_DIAGONAL * 16.0 / 9.0, TOLERANCE)
	assert_float(settings.size).is_less(_fit(BOX, _whole(PHONE)).size)


func test_a_margin_leaves_that_share_of_the_screen_free_on_each_side() -> void:
	var settings: CameraFrameSettings = CameraFrameSettings.to_fit_bounds(
		BOX, ELEVATION, _whole(PHONE), 0.1
	)

	assert_float(settings.size).is_equal_approx(_fit(BOX, _whole(PHONE)).size / 0.8, TOLERANCE)


func test_a_tall_box_is_fitted_between_the_dynamic_island_and_the_home_indicator() -> void:
	var settings: CameraFrameSettings = _fit(TOWER, DeviceScreen.new(PHONE, PHONE_SAFE))

	assert_float(settings.size).is_equal_approx(
		TOWER_HEIGHT_ON_SCREEN * PHONE.y / PHONE_SAFE.size.y, TOLERANCE
	)


func test_a_screen_that_is_all_safe_needs_no_offset() -> void:
	var settings: CameraFrameSettings = _fit(BOX, _whole(PHONE))

	assert_vector(settings.offset).is_equal_approx(Vector2.ZERO, Vector2(TOLERANCE, TOLERANCE))


func test_a_safe_area_lower_on_the_screen_moves_the_view_up() -> void:
	var settings: CameraFrameSettings = _fit(BOX, DeviceScreen.new(PHONE, PHONE_SAFE))

	# The safe area's centre is 14 points below the screen's.
	var expected := Vector2(0.0, 14.0 * settings.size / PHONE.y)
	assert_vector(settings.offset).is_equal_approx(expected, Vector2(TOLERANCE, TOLERANCE))


func test_a_safe_area_to_the_right_moves_the_view_left() -> void:
	var screen := DeviceScreen.new(Vector2(800.0, 800.0), Rect2(100.0, 0.0, 700.0, 800.0))

	var settings: CameraFrameSettings = _fit(BOX, screen)

	var expected := Vector2(-50.0 * settings.size / 800.0, 0.0)
	assert_vector(settings.offset).is_equal_approx(expected, Vector2(TOLERANCE, TOLERANCE))


func test_margins_that_leave_no_room_still_give_a_usable_size() -> void:
	var settings: CameraFrameSettings = CameraFrameSettings.to_fit_bounds(
		BOX, ELEVATION, DeviceScreen.new(PHONE, PHONE_SAFE), 0.5
	)

	assert_bool(is_finite(settings.size)).is_true()
	assert_float(settings.size).is_greater(0.0)


func test_apply_to_gives_a_camera_no_perspective_and_the_size_and_offset() -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	var settings := CameraFrameSettings.new()
	settings.size = 4.5
	settings.offset = Vector2(0.2, -0.3)

	settings.apply_to(camera)

	assert_int(camera.projection).is_equal(Camera3D.PROJECTION_ORTHOGONAL)
	assert_float(camera.size).is_equal_approx(4.5, TOLERANCE)
	assert_float(camera.h_offset).is_equal_approx(0.2, TOLERANCE)
	assert_float(camera.v_offset).is_equal_approx(-0.3, TOLERANCE)


func _fit(bounds: AABB, screen: DeviceScreen) -> CameraFrameSettings:
	return CameraFrameSettings.to_fit_bounds(bounds, ELEVATION, screen, 0.0)


func _whole(size: Vector2) -> DeviceScreen:
	return DeviceScreen.new(size, Rect2(Vector2.ZERO, size))
