extends GdUnitTestSuite
## LevelEditorRampGuide: what it draws lies over the level wherever the HUD it is in starts,
## and it leaves the mouse to the level. EDIT-09.

const GRID: CourseGridData = preload("res://resources/core/tile_libraries/course_tiles.tres").grid

var _guide: LevelEditorRampGuide
var _camera: Camera3D


func before_test() -> void:
	_camera = auto_free(Camera3D.new())
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_camera)
	_camera.look_at_from_position(Vector3(2.0, 2.0, 2.0), Vector3.ZERO)
	_camera.make_current()
	var hud: Control = auto_free(Control.new())
	hud.position = Vector2(30.0, 40.0)
	add_child(hud)
	_guide = LevelEditorRampGuide.new()
	_guide.grid = GRID
	hud.add_child(_guide)


func test_what_it_draws_lies_over_the_level_in_a_hud_out_of_the_corner() -> void:
	var point := Vector3(0.5, 0.2, 0.3)

	var drawn: Vector2 = _guide.on_screen([point])[0]

	var shown: Vector2 = _guide.get_global_transform() * drawn
	assert_vector(shown).is_equal_approx(_camera.unproject_position(point), Vector2.ONE * 0.01)


func test_the_mouse_goes_through_it_to_the_level() -> void:
	assert_int(_guide.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
