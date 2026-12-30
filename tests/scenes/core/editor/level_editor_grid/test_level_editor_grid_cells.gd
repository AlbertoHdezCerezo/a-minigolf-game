extends GdUnitTestSuite
## The level editor's grid: which cell a point of the world or a place on the screen is
## over. TILE-01, TILE-02, ARC-23.

const GRID: PackedScene = preload(
	"res://scenes/core/editor/level_editor_grid/level_editor_grid.tscn"
)
const NO_GRID_ERROR: String = "LevelEditorGrid has no grid to count cells on."

var _grid: LevelEditorGrid


func before_test() -> void:
	_grid = auto_free(GRID.instantiate())
	_grid.grid = CourseGridData.new()
	add_child(_grid)


func test_a_point_in_the_middle_of_a_cell_is_over_that_cell() -> void:
	assert_vector(_grid.cell_at_point(Vector3(0.5, 0.0, -0.75))).is_equal(Vector2i(2, -3))


func test_a_point_is_over_the_cell_whose_middle_is_nearest() -> void:
	assert_vector(_grid.cell_at_point(Vector3(0.12, 0.0, 0.13))).is_equal(Vector2i(0, 1))


func test_a_point_above_the_grid_is_over_the_cell_below_it() -> void:
	assert_vector(_grid.cell_at_point(Vector3(0.25, 3.0, 0.0))).is_equal(Vector2i(1, 0))


func test_a_point_on_a_border_is_over_the_cell_further_along() -> void:
	assert_vector(_grid.cell_at_point(Vector3(0.125, 0.0, -0.125))).is_equal(Vector2i(1, 0))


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
