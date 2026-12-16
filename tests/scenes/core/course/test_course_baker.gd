extends GdUnitTestSuite
## CourseBaker: it refuses to bake without a place to save, without a layout, or with a surface
## that has nothing to bake, and then saves nothing. ARC-05.

const SOURCE_SCENE: PackedScene = preload("res://scenes/core/course/prototype_level_csg.tscn")
const BAKED_PATH: String = "user://test_course_baker.tscn"

var _baker: CourseBaker


func before_test() -> void:
	_baker = SOURCE_SCENE.instantiate()
	_baker.baked_path = BAKED_PATH
	add_child(_baker)
	auto_free(_baker)
	await get_tree().process_frame


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BAKED_PATH))


func test_a_bake_without_a_path_fails() -> void:
	_baker.baked_path = ""

	await (
		assert_error(func() -> void: assert_int(await _baker.bake()).is_equal(ERR_FILE_BAD_PATH))
		. is_push_error("CourseBaker: set baked_path before baking.")
	)


func test_a_bake_without_a_layout_fails_and_saves_nothing() -> void:
	_baker.layout = null

	await (
		assert_error(func() -> void: assert_int(await _baker.bake()).is_equal(ERR_UNCONFIGURED))
		. is_push_error("CourseBaker: set layout before baking.")
	)
	assert_bool(FileAccess.file_exists(BAKED_PATH)).is_false()


func test_a_bake_with_no_walls_fails_and_saves_nothing() -> void:
	for wall: Node in _baker.get_node(^"%Walls").get_children():
		wall.free()
	await get_tree().process_frame

	await (
		assert_error(func() -> void: assert_int(await _baker.bake()).is_equal(ERR_CANT_CREATE))
		. is_push_error(any_string())
	)
	assert_bool(FileAccess.file_exists(BAKED_PATH)).is_false()
