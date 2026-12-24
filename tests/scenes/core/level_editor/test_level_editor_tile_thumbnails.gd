extends GdUnitTestSuite
## LevelEditorTileThumbnails: a picture is a level of one tile seen from the editor's angle,
## every tile of one cell as large and standing on the same line. Pictures are drawn only
## where there is a screen.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

var _thumbnails: LevelEditorTileThumbnails


func before_test() -> void:
	_thumbnails = auto_free(LevelEditorTileThumbnails.new())
	_thumbnails.tileset = TILESET
	add_child(_thumbnails)


func test_a_picture_is_of_the_tile_alone_in_its_turn_on_a_thin_slab() -> void:
	var ramp: CourseTile = TILESET.find(&"ramp_long")

	var level: LevelData = LevelEditorTileThumbnails.one_tile_level(ramp, 1)

	assert_int(level.layers.size()).is_equal(1)
	assert_int(level.layers[0].tiles.size()).is_equal(1)
	assert_bool(level.tile_at(0, Vector2i.ZERO).equals(LevelTile.new(&"ramp_long", 1))).is_true()
	for cell: Vector2i in ramp.cells_at(1):
		assert_bool(level.has_ground(cell)).is_false()


func test_a_tile_of_one_cell_takes_the_same_share_of_every_picture() -> void:
	var tile_size: float = TILESET.grid.tile_size
	var flat := AABB(Vector3(-0.5, 0.0, -0.5) * tile_size, Vector3(1.0, 0.0, 1.0) * tile_size)
	var walled := AABB(flat.position, flat.size + Vector3.UP * TILESET.grid.wall_height)
	var across: float = tile_size * sqrt(2.0)

	var size: float = LevelEditorTileThumbnails.view_size(flat)

	assert_float(size).is_equal_approx(across / LevelEditorTileThumbnails.WIDTH_SHARE, 0.0001)
	assert_float(LevelEditorTileThumbnails.view_size(walled)).is_equal_approx(size, 0.0001)


func test_a_tile_too_large_for_the_picture_is_shown_smaller() -> void:
	var tile_size: float = TILESET.grid.tile_size
	var one := AABB(Vector3(-0.5, 0.0, -0.5) * tile_size, Vector3(1.0, 0.0, 1.0) * tile_size)
	var long := AABB(one.position, Vector3(2.0, 0.0, 1.0) * tile_size)
	var tall := AABB(one.position, Vector3(1.0, 8.0, 1.0) * tile_size)

	assert_float(LevelEditorTileThumbnails.view_size(long)).is_equal_approx(
		LevelEditorTileThumbnails.view_size(one) * 1.5, 0.0001
	)
	assert_float(LevelEditorTileThumbnails.view_size(tall)).is_greater(
		LevelEditorTileThumbnails.view_size(one)
	)


func test_the_camera_looks_from_the_editors_angle_with_the_tile_near_the_bottom() -> void:
	var tile_size: float = TILESET.grid.tile_size
	var box := AABB(Vector3(-0.5, -0.25, -0.5) * tile_size, Vector3(1.0, 0.25, 1.0) * tile_size)

	var from: Transform3D = LevelEditorTileThumbnails.view_from(box)
	var size: float = LevelEditorTileThumbnails.view_size(box)

	var looking: Vector3 = -from.basis.z
	assert_float(rad_to_deg(asin(-looking.y))).is_equal_approx(
		LevelEditorView.ELEVATION_DEGREES, 0.001
	)
	var lowest: float = INF
	var across := Vector2(INF, -INF)
	for index: int in 8:
		var seen: Vector3 = from.affine_inverse() * box.get_endpoint(index)
		lowest = minf(lowest, seen.y)
		across = Vector2(minf(across.x, seen.x), maxf(across.y, seen.x))
		assert_float(seen.z).is_less(0.0)
	assert_float(lowest).is_equal_approx(
		size * (LevelEditorTileThumbnails.BOTTOM_SHARE - 0.5), 0.0001
	)
	assert_float(across.x + across.y).is_equal_approx(0.0, 0.0001)


func test_a_picture_not_made_yet_is_asked_for_once_where_there_is_a_screen() -> void:
	var can_draw: bool = DisplayServer.get_name() != "headless"

	assert_object(_thumbnails.texture_of(&"floor", 0)).is_null()
	assert_object(_thumbnails.texture_of(&"floor", 4)).is_null()

	assert_int(_thumbnails.get_waiting_count()).is_equal(1 if can_draw else 0)

	_thumbnails.forget()

	assert_int(_thumbnails.get_waiting_count()).is_equal(0)


func test_a_picture_it_is_given_is_not_asked_for_again() -> void:
	var kept := ImageTexture.new()
	_thumbnails.pictures = {"floor 1": kept}

	assert_object(_thumbnails.texture_of(&"floor", 1)).is_same(kept)
	assert_object(_thumbnails.texture_of(&"floor", 5)).is_same(kept)
	assert_int(_thumbnails.get_waiting_count()).is_equal(0)

	_thumbnails.forget()

	assert_object(_thumbnails.texture_of(&"floor", 1)).is_null()
