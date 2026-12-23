extends GdUnitTestSuite
## LevelEditorLevelPictures: a level fits its picture from the editor's angle, a small one
## stays small, and the pictures asked for are kept and forgotten. Pictures are drawn only
## with a screen, so the drawing itself is checked in the running game.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const ASPECT: float = 262.0 / 150.0

var _pictures: LevelEditorLevelPictures


func before_test() -> void:
	_pictures = auto_free(LevelEditorLevelPictures.new())
	_pictures.tileset = TILESET
	add_child(_pictures)


func test_a_level_takes_its_share_of_the_picture() -> void:
	var wide := AABB(Vector3.ZERO, Vector3(8.0, 0.25, 8.0))
	var seen: Rect2 = LevelEditorTileThumbnails.seen(wide)

	var size: float = LevelEditorLevelPictures.view_size(wide, ASPECT, 1.0)

	assert_float(seen.size.x / (size * ASPECT)).is_less_equal(
		LevelEditorLevelPictures.WIDTH_SHARE + 0.001
	)
	assert_float(seen.size.y / size).is_less_equal(LevelEditorLevelPictures.HEIGHT_SHARE + 0.001)
	var is_width_full: bool = is_equal_approx(
		seen.size.x / (size * ASPECT), LevelEditorLevelPictures.WIDTH_SHARE
	)
	var is_height_full: bool = is_equal_approx(
		seen.size.y / size, LevelEditorLevelPictures.HEIGHT_SHARE
	)
	assert_bool(is_width_full or is_height_full).is_true()


func test_a_small_level_stays_small() -> void:
	var one_tile := AABB(Vector3.ZERO, Vector3(0.25, 0.05, 0.25))

	assert_float(LevelEditorLevelPictures.view_size(one_tile, ASPECT, 1.125)).is_equal(1.125)


func test_the_camera_looks_at_the_middle_of_the_level_from_the_editors_angle() -> void:
	var box := AABB(Vector3(2.0, 0.0, -1.0), Vector3(3.0, 0.5, 1.0))

	var from: Transform3D = LevelEditorLevelPictures.view_from(box)

	assert_bool(from.basis.is_equal_approx(LevelEditorTileThumbnails.view_basis())).is_true()
	var to_middle: Vector3 = box.get_center() - from.origin
	# The middle of the box is straight ahead: no way across or up from the camera.
	assert_float(to_middle.dot(from.basis.x)).is_equal_approx(0.0, 0.001)
	assert_float(to_middle.dot(from.basis.y)).is_equal_approx(0.0, 0.001)
	assert_float(to_middle.dot(from.basis.z)).is_less(0.0)


func test_without_a_screen_no_picture_is_made_or_waited_for() -> void:
	var level := LevelData.new()
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))
	var biome: BiomeConfig = BiomeLibrary.new().read(BiomeLibrary.DEFAULT).biome

	assert_object(_pictures.texture_of("user://a.json", level, biome)).is_null()

	assert_int(_pictures.get_waiting_count()).is_equal(0)
	_pictures.forget()
	assert_int(_pictures.get_waiting_count()).is_equal(0)
