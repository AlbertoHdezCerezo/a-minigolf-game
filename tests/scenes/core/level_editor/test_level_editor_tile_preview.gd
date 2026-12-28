extends GdUnitTestSuite
## LevelEditorTilePreview: it is given a tile and shows it baked, alone, seen from the
## editor's angle, every tile of one cell as large and standing on the same line, turned
## as it is told. ARC-21, TILE-07.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")

var _preview: LevelEditorTilePreview


func before_test() -> void:
	_preview = auto_free(LevelEditorTilePreview.new())
	add_child(_preview)


func _camera_showing(id: StringName) -> Camera3D:
	_preview.tile = LIBRARY.find(id)
	return _preview.get_camera_3d()


func test_a_tile_of_one_cell_takes_the_same_share_of_every_picture() -> void:
	var across: float = LIBRARY.grid.tile_size * sqrt(2.0)

	var floor_size: float = _camera_showing(&"floor").size

	assert_float(floor_size).is_equal_approx(across / LevelEditorTilePreview.WIDTH_SHARE, 0.0001)
	assert_float(_camera_showing(&"bumper_post").size).is_equal_approx(floor_size, 0.0001)


func test_a_tile_too_large_for_the_picture_is_shown_smaller() -> void:
	var floor_size: float = _camera_showing(&"floor").size

	assert_float(_camera_showing(&"ramp_long").size).is_greater(floor_size)


func test_the_camera_looks_from_the_editors_angle_with_the_tile_near_the_bottom() -> void:
	var camera: Camera3D = _camera_showing(&"ramp_long")
	var box: AABB = _preview.get_course().playing_bounds
	box.position.y -= LIBRARY.grid.height_step
	box.size.y += LIBRARY.grid.height_step

	var looking: Vector3 = -camera.transform.basis.z
	assert_float(rad_to_deg(asin(-looking.y))).is_equal_approx(
		LevelEditorTilePreview.ELEVATION_DEGREES, 0.001
	)
	var lowest: float = INF
	var across := Vector2(INF, -INF)
	for index: int in 8:
		var seen: Vector3 = camera.transform.affine_inverse() * box.get_endpoint(index)
		lowest = minf(lowest, seen.y)
		across = Vector2(minf(across.x, seen.x), maxf(across.y, seen.x))
		assert_float(seen.z).is_less(0.0)
	assert_float(lowest).is_equal_approx(
		camera.size * (LevelEditorTilePreview.BOTTOM_SHARE - 0.5), 0.0001
	)
	assert_float(across.x + across.y).is_equal_approx(0.0, 0.0001)


func test_a_tile_given_is_baked_and_shown_with_nothing_for_a_ball_to_touch() -> void:
	_preview.tile = LIBRARY.find(&"cup")

	var course: Course = _preview.get_course()
	assert_object(course.get_parent()).is_same(_preview)
	assert_array(course.find_children("*", "MeshInstance3D", true, false)).is_not_empty()
	assert_array(course.find_children("*", "CollisionObject3D", true, false)).is_empty()
	assert_object(course.cup).is_null()
	assert_int(_preview.render_target_update_mode).is_equal(SubViewport.UPDATE_ONCE)


func test_another_tile_takes_the_place_of_the_one_before() -> void:
	_preview.tile = LIBRARY.find(&"floor")
	var first: Course = _preview.get_course()

	_preview.tile = LIBRARY.find(&"ramp_long")

	assert_object(_preview.get_course()).is_not_same(first)
	assert_float(_preview.get_course().playing_bounds.size.x).is_greater(
		first.playing_bounds.size.x
	)


func test_no_tile_shows_nothing() -> void:
	_preview.tile = LIBRARY.find(&"floor")

	_preview.tile = null

	assert_object(_preview.get_course()).is_null()


func test_a_water_tile_is_shown_with_its_mirror_drawn_once() -> void:
	_preview.tile = LIBRARY.find(&"water")

	var water: Water = _preview.get_course().waters[0]
	var mirror: SubViewport = water.get_node("%Mirror")
	var mirror_camera: Camera3D = water.get_node("%MirrorCamera")
	assert_int(mirror.render_target_update_mode).is_equal(SubViewport.UPDATE_ONCE)
	assert_bool(water.is_processing()).is_false()
	assert_float(mirror_camera.size).is_equal_approx(_preview.get_camera_3d().size, 0.0001)


func test_the_mirror_of_a_water_tile_sees_as_the_camera_does_after_another_tile() -> void:
	_preview.tile = LIBRARY.find(&"ramp_long")
	await get_tree().physics_frame
	await get_tree().process_frame

	_preview.tile = LIBRARY.find(&"water")

	var water: Water = _preview.get_course().waters[0]
	var mirror_camera: Camera3D = water.get_node("%MirrorCamera")
	assert_vector(mirror_camera.global_position).is_equal_approx(
		_preview.get_camera_3d().global_position, Vector3.ONE * 0.0001
	)


func test_a_tile_turned_a_quarter_is_baked_turned() -> void:
	_preview.tile = LIBRARY.find(&"ramp_long")
	var straight: Vector3 = _preview.get_course().playing_bounds.size

	_preview.quarter_turns = 1

	var turned: Vector3 = _preview.get_course().playing_bounds.size
	assert_float(turned.x).is_equal_approx(straight.z, 0.0001)
	assert_float(turned.z).is_equal_approx(straight.x, 0.0001)
