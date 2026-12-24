extends GdUnitTestSuite
## LevelEditorTilePreview: it is given a tile and shows it baked, alone, seen from the
## editor's angle, every tile of one cell as large and standing on the same line. ARC-21.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")

var _preview: LevelEditorTilePreview


func before_test() -> void:
	_preview = auto_free(LevelEditorTilePreview.new())
	add_child(_preview)


func test_a_picture_is_of_the_tile_alone_in_its_turn_on_a_thin_slab() -> void:
	var ramp: CourseTile = LIBRARY.find(&"ramp_long")

	var level: LevelData = LevelEditorTilePreview.one_tile_level(ramp, 1)

	assert_int(level.layers.size()).is_equal(1)
	assert_int(level.layers[0].tiles.size()).is_equal(1)
	assert_bool(level.tile_at(0, Vector2i.ZERO).equals(LevelTile.new(&"ramp_long", 1))).is_true()
	for cell: Vector2i in ramp.cells_at(1):
		assert_bool(level.has_ground(cell)).is_false()


func test_a_tile_of_one_cell_takes_the_same_share_of_every_picture() -> void:
	var tile_size: float = LIBRARY.grid.tile_size
	var flat := AABB(Vector3(-0.5, 0.0, -0.5) * tile_size, Vector3(1.0, 0.0, 1.0) * tile_size)
	var walled := AABB(flat.position, flat.size + Vector3.UP * LIBRARY.grid.wall_height)
	var across: float = tile_size * sqrt(2.0)

	var size: float = LevelEditorTilePreview.view_size(flat)

	assert_float(size).is_equal_approx(across / LevelEditorTilePreview.WIDTH_SHARE, 0.0001)
	assert_float(LevelEditorTilePreview.view_size(walled)).is_equal_approx(size, 0.0001)


func test_a_tile_too_large_for_the_picture_is_shown_smaller() -> void:
	var tile_size: float = LIBRARY.grid.tile_size
	var one := AABB(Vector3(-0.5, 0.0, -0.5) * tile_size, Vector3(1.0, 0.0, 1.0) * tile_size)
	var long := AABB(one.position, Vector3(2.0, 0.0, 1.0) * tile_size)
	var tall := AABB(one.position, Vector3(1.0, 8.0, 1.0) * tile_size)

	assert_float(LevelEditorTilePreview.view_size(long)).is_equal_approx(
		LevelEditorTilePreview.view_size(one) * 1.5, 0.0001
	)
	assert_float(LevelEditorTilePreview.view_size(tall)).is_greater(
		LevelEditorTilePreview.view_size(one)
	)


func test_the_camera_looks_from_the_editors_angle_with_the_tile_near_the_bottom() -> void:
	var tile_size: float = LIBRARY.grid.tile_size
	var box := AABB(Vector3(-0.5, -0.25, -0.5) * tile_size, Vector3(1.0, 0.25, 1.0) * tile_size)

	var from: Transform3D = LevelEditorTilePreview.view_from(box)
	var size: float = LevelEditorTilePreview.view_size(box)

	var looking: Vector3 = -from.basis.z
	assert_float(rad_to_deg(asin(-looking.y))).is_equal_approx(
		LevelEditorTilePreview.ELEVATION_DEGREES, 0.001
	)
	var lowest: float = INF
	var across := Vector2(INF, -INF)
	for index: int in 8:
		var seen: Vector3 = from.affine_inverse() * box.get_endpoint(index)
		lowest = minf(lowest, seen.y)
		across = Vector2(minf(across.x, seen.x), maxf(across.y, seen.x))
		assert_float(seen.z).is_less(0.0)
	assert_float(lowest).is_equal_approx(size * (LevelEditorTilePreview.BOTTOM_SHARE - 0.5), 0.0001)
	assert_float(across.x + across.y).is_equal_approx(0.0, 0.0001)


func test_a_tile_given_is_baked_and_shown_with_nothing_for_a_ball_to_touch() -> void:
	_preview.tile = LIBRARY.find(&"cup")

	var course: Course = _preview.get_course()
	assert_object(course.get_parent()).is_same(_preview)
	assert_array(course.find_children("*", "MeshInstance3D", true, false)).is_not_empty()
	assert_array(course.find_children("*", "CollisionObject3D", true, false)).is_empty()
	assert_object(course.cup).is_null()
	assert_int(_preview.render_target_update_mode).is_equal(SubViewport.UPDATE_ONCE)


func test_another_tile_or_turn_takes_the_place_of_the_one_before() -> void:
	_preview.tile = LIBRARY.find(&"floor")
	var first: Course = _preview.get_course()

	_preview.tile = LIBRARY.find(&"ramp_long")
	var long: Course = _preview.get_course()
	_preview.turns = 1

	assert_object(long).is_not_same(first)
	assert_object(_preview.get_course()).is_not_same(long)
	assert_float(_preview.get_course().playing_bounds.size.z).is_equal_approx(
		long.playing_bounds.size.x, 0.0001
	)


func test_no_tile_shows_nothing() -> void:
	_preview.tile = LIBRARY.find(&"floor")

	_preview.tile = null

	assert_object(_preview.get_course()).is_null()
