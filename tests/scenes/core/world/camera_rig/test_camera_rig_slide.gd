extends GdUnitTestSuite
## CameraRig: its picture slides down the screen by pixels, and by as much as a hole that many
## metres lower would show, while nothing in the world moves. FLOW-08, ARC-34.

const RIG_SCENE: PackedScene = preload("res://scenes/core/world/camera_rig/camera_rig.tscn")
const PHONE: Vector2i = Vector2i(402, 874)
const HOLE: AABB = AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, 0.5, 2.0))
const POINT: Vector3 = Vector3(0.3, 0.2, -0.4)
const PIXEL: float = 0.05

var _rig: CameraRig


func before_test() -> void:
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = PHONE
	add_child(screen)
	_rig = RIG_SCENE.instantiate()
	_rig.config = CameraConfig.new()
	screen.add_child(_rig)
	_rig.frame(HOLE)


func test_the_picture_slides_down_by_pixels() -> void:
	var before: Vector2 = _on_screen(POINT)

	_rig.slide_picture(40.0, 0.0)

	assert_vector(_on_screen(POINT)).is_equal_approx(
		before + Vector2(0.0, 40.0), Vector2.ONE * PIXEL
	)


func test_a_lift_adds_to_the_slide_and_stays_through_it() -> void:
	var before: Vector2 = _on_screen(POINT)
	_rig.lift_picture(30.0)
	_rig.slide_picture(40.0, 0.0)

	assert_vector(_on_screen(POINT)).is_equal_approx(
		before + Vector2(0.0, 10.0), Vector2.ONE * PIXEL
	)

	_rig.lift_picture(0.0)
	_rig.slide_picture(0.0, 0.0)
	assert_vector(_on_screen(POINT)).is_equal_approx(before, Vector2.ONE * PIXEL)


func test_slid_by_metres_a_point_shows_where_one_that_much_lower_did() -> void:
	var lower: Vector2 = _on_screen(POINT + Vector3.DOWN * 0.5)

	_rig.slide_picture(0.0, 0.5)

	assert_vector(_on_screen(POINT)).is_equal_approx(lower, Vector2.ONE * PIXEL)


func test_the_picture_shows_smaller_about_the_middle_of_the_screen() -> void:
	var middle := Vector2(PHONE) / 2.0
	var before: Vector2 = _on_screen(POINT)

	_rig.slide_picture(0.0, 0.0, 0.5)

	assert_vector(_on_screen(POINT)).is_equal_approx(
		middle + (before - middle) * 0.5, Vector2.ONE * PIXEL
	)


func _on_screen(point: Vector3) -> Vector2:
	return _rig.get_viewport().get_camera_3d().unproject_position(point)
