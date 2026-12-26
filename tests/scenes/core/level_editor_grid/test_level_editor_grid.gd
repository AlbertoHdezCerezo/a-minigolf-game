extends GdUnitTestSuite
## The level editor's grid: which cell a point or a place on the screen is over, and where
## it draws its lines and its highlight. TILE-01, TILE-02, EDIT-02, EDIT-04, ARC-23.

const GRID: PackedScene = preload("res://scenes/core/level_editor_grid/level_editor_grid.tscn")
const TOLERANCE: float = 0.0001
const NO_GRID_ERROR: String = "LevelEditorGrid has no grid to count cells on."

var _grid: LevelEditorGrid
var _plane: MeshInstance3D
var _material: ShaderMaterial


func before_test() -> void:
	_grid = auto_free(GRID.instantiate())
	_grid.config = _grid.config.duplicate()
	_grid.grid = CourseGridData.new()
	add_child(_grid)
	_plane = _grid.get_node("%Plane")
	_material = _plane.material_override


func test_a_point_in_the_middle_of_a_cell_is_over_that_cell() -> void:
	assert_vector(_grid.cell_at_point(Vector3(0.5, 0.0, -0.75))).is_equal(Vector2i(2, -3))


func test_a_point_is_over_the_cell_whose_middle_is_nearest() -> void:
	assert_vector(_grid.cell_at_point(Vector3(0.12, 0.0, 0.13))).is_equal(Vector2i(0, 1))


func test_a_point_on_a_border_is_over_the_cell_further_along() -> void:
	assert_vector(_grid.cell_at_point(Vector3(0.125, 0.0, -0.125))).is_equal(Vector2i(1, 0))


func test_a_point_above_the_grid_is_over_the_cell_below_it() -> void:
	assert_vector(_grid.cell_at_point(Vector3(0.25, 3.0, 0.0))).is_equal(Vector2i(1, 0))


func test_cells_are_counted_from_where_the_grid_is() -> void:
	_grid.position = Vector3(1.0, 0.0, 0.5)

	assert_vector(_grid.cell_at_point(Vector3(1.0, 0.0, 0.5))).is_equal(Vector2i.ZERO)


func test_a_place_on_the_screen_is_over_the_cell_that_shows_there() -> void:
	var camera: Camera3D = _add_camera()
	var on_screen: Vector2 = camera.unproject_position(Vector3(0.5, 0.0, -0.25))

	assert_vector(_grid.cell_at_screen(camera, on_screen)).is_equal(Vector2i(2, -1))


func test_a_place_on_the_screen_is_looked_up_on_the_layer_of_the_grid() -> void:
	var camera: Camera3D = _add_camera()
	_grid.layer = 8
	var on_screen: Vector2 = camera.unproject_position(Vector3(0.5, 0.5, -0.25))

	assert_vector(_grid.cell_at_screen(camera, on_screen)).is_equal(Vector2i(2, -1))


func test_it_is_drawn_just_above_its_layer() -> void:
	_grid.layer = 4

	assert_float(_plane.position.y).is_equal_approx(0.25 + _grid.config.lift, TOLERANCE)


func test_it_is_drawn_over_its_area_and_the_fade_round_it() -> void:
	_grid.config.set_value(&"fade_distance", 1.0)
	_grid.area = Rect2i(0, 0, 4, 2)

	assert_vector(_plane.position * Vector3(1.0, 0.0, 1.0)).is_equal_approx(
		Vector3(0.375, 0.0, 0.125), Vector3.ONE * TOLERANCE
	)
	assert_vector(_plane.scale).is_equal_approx(Vector3(3.0, 1.0, 2.5), Vector3.ONE * TOLERANCE)


func test_a_highlighted_cell_is_filled_at_its_middle() -> void:
	_grid.highlight(Vector2i(2, -1))

	assert_bool(_material.get_shader_parameter(&"is_highlighting")).is_true()
	assert_vector(_material.get_shader_parameter(&"highlight_center")).is_equal_approx(
		Vector2(0.5, -0.25), Vector2.ONE * TOLERANCE
	)


func test_no_cell_is_filled_once_the_highlight_is_cleared() -> void:
	_grid.highlight(Vector2i(2, -1))

	_grid.clear_highlight()

	assert_bool(_material.get_shader_parameter(&"is_highlighting")).is_false()


func test_a_change_to_its_config_shows_at_once() -> void:
	_grid.config.set_value(&"line_opacity", 0.5)

	var line: Color = _material.get_shader_parameter(&"line_color")
	assert_float(line.a).is_equal_approx(0.5, TOLERANCE)


func test_it_stops_listening_to_a_config_it_no_longer_uses() -> void:
	var old: LevelEditorGridConfig = _grid.config

	_grid.config = old.duplicate()

	assert_array(old.changed.get_connections()).is_empty()


func test_nothing_is_drawn_without_the_sizes_of_the_grid() -> void:
	_grid.grid = null

	assert_bool(_plane.visible).is_false()


func test_a_point_is_over_no_cell_without_the_sizes_of_the_grid() -> void:
	_grid.grid = null
	var cells: Array[Vector2i] = []

	await (
		assert_error(func() -> void: cells.append(_grid.cell_at_point(Vector3.ONE)))
		. is_push_error(NO_GRID_ERROR)
	)

	assert_array(cells).is_equal([Vector2i.ZERO])


func test_a_place_on_the_screen_is_over_no_cell_without_the_sizes_of_the_grid() -> void:
	var camera: Camera3D = _add_camera()
	_grid.grid = null
	var cells: Array[Vector2i] = []

	await (
		assert_error(func() -> void: cells.append(_grid.cell_at_screen(camera, Vector2.ONE)))
		. is_push_error(NO_GRID_ERROR)
	)

	assert_array(cells).is_equal([Vector2i.ZERO])


## A camera that looks down at the grid at an angle, as the game's does.
func _add_camera() -> Camera3D:
	var camera: Camera3D = auto_free(Camera3D.new())
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.look_at_from_position(Vector3(5.0, 7.0, 5.0), Vector3.ZERO)
	return camera
