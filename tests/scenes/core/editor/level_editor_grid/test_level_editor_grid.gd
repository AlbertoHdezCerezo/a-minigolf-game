extends GdUnitTestSuite
## The level editor's grid: where it draws its lines, its frame and the glass under the layer.
## TILE-02, EDIT-02, EDIT-05.

const GRID: PackedScene = preload(
	"res://scenes/core/editor/level_editor_grid/level_editor_grid.tscn"
)
const TOLERANCE: float = 0.0001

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


func test_the_glass_lies_over_the_area_just_under_the_water_of_the_layer() -> void:
	_grid.area = Rect2i(0, 0, 4, 2)
	_grid.layer = 4

	var glass: MeshInstance3D = _grid.get_node("%Glass")
	var height: float = 0.25 - _grid.grid.water_depth - _grid.config.lift
	assert_vector(glass.position).is_equal_approx(
		Vector3(0.375, height, 0.125), Vector3.ONE * TOLERANCE
	)
	assert_vector(glass.scale).is_equal_approx(Vector3(1.0, 1.0, 0.5), Vector3.ONE * TOLERANCE)


func test_the_glass_can_be_left_out() -> void:
	_grid.is_glass_shown = false

	assert_bool((_grid.get_node("%Glass") as MeshInstance3D).visible).is_false()
	assert_bool(_plane.visible).is_true()


func test_the_lines_hide_and_leave_the_glass() -> void:
	_grid.are_lines_shown = false

	assert_bool((_grid.get_node("%Plane") as Node3D).visible).is_false()
	assert_bool((_grid.get_node("%Glass") as Node3D).visible).is_true()


func test_the_glass_takes_its_look_from_the_config() -> void:
	_grid.config.set_value(&"glass_color", Color.RED)
	_grid.config.set_value(&"glass_opacity", 0.5)

	var material: StandardMaterial3D = (
		(_grid.get_node("%Glass") as MeshInstance3D).material_override
	)
	assert_bool(material.albedo_color.is_equal_approx(Color(Color.RED, 0.5))).is_true()


func test_the_frame_takes_the_colour_of_the_lines() -> void:
	_grid.config.set_value(&"line_color", Color.GREEN)

	var frame: Color = _material.get_shader_parameter(&"frame_color")
	assert_bool(frame.is_equal_approx(Color(Color.GREEN, _grid.config.frame_opacity))).is_true()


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
