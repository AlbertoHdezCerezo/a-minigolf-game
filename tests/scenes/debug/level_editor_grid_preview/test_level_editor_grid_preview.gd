extends GdUnitTestSuite
## The preview of the level editor's grid: the mouse highlights a cell and keys change the
## layer and hide the grid. EDIT-02, EDIT-04.

const PREVIEW: PackedScene = preload(
	"res://scenes/debug/level_editor_grid_preview/level_editor_grid_preview.tscn"
)

var _camera: Camera3D
var _grid: LevelEditorGrid
var _material: ShaderMaterial


func before_test() -> void:
	var preview: Node3D = auto_free(PREVIEW.instantiate())
	add_child(preview)
	_camera = preview.get_node("%Camera")
	_grid = preview.get_node("%Grid")
	var plane: MeshInstance3D = _grid.get_node("%Plane")
	_material = plane.material_override


func test_the_cell_under_the_mouse_is_highlighted() -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _camera.unproject_position(Vector3(0.5, 0.0, 0.25))

	get_viewport().push_input(motion, true)

	assert_bool(_material.get_shader_parameter(&"is_highlighting")).is_true()
	assert_vector(_material.get_shader_parameter(&"highlight_center")).is_equal_approx(
		Vector2(0.5, 0.25), Vector2.ONE * 0.0001
	)


func test_up_moves_the_grid_one_layer_up() -> void:
	_press(&"ui_up")

	assert_int(_grid.layer).is_equal(1)


func test_down_moves_the_grid_one_layer_down_and_stops_at_the_lowest() -> void:
	_press(&"ui_up")

	_press(&"ui_down")
	_press(&"ui_down")

	assert_int(_grid.layer).is_equal(0)


func test_accept_hides_the_grid() -> void:
	_press(&"ui_accept")

	assert_bool(_grid.visible).is_false()


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)
