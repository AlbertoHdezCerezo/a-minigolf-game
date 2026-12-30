extends GdUnitTestSuite
## LevelEditorLoop, the draw tile tool: the mouse draws and erases on the level, the cell
## under it is marked, R turns the tile, T opens the tiles, and Esc calls a drag off first and
## then puts the tiles away. EDIT-04, EDIT-06, EDIT-08, ARC-24.

const LOOP: PackedScene = preload("res://scenes/core/editor/level_editor/level_editor_loop.tscn")

var _loop: LevelEditorLoop
var _hud: LevelEditorHud
var _tiles: LevelEditorTilesPanel
var _grid: LevelEditorGrid
var _tabs: LevelEditorTabs
## The middle of the view, and a point a few cells beside it.
var _middle: Vector2
var _beside: Vector2


func before_test() -> void:
	_loop = auto_free(LOOP.instantiate())
	# The levels saved on this computer are not the test's.
	_loop.library = HoleLibrary.new(
		PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY, "user://test_level_editor_loop"])
	)
	add_child(_loop)
	_loop.start()
	_loop.has_focus = true
	_tabs = _loop.get_node("%Tabs")
	_tabs.new_requested.emit()
	_hud = _tabs.get_hud()
	_tiles = _hud.get_tools().get_options().get_child(0)
	_grid = _loop.get_node("%View").get_node("%Grid")
	_middle = get_viewport().get_visible_rect().get_center()
	_beside = _middle + Vector2(120.0, 0.0)


func test_the_mouse_draws_where_it_points_in_one_step() -> void:
	_press(_middle)
	_move(_beside)
	_release(_beside)

	var camera: Camera3D = get_viewport().get_camera_3d()
	assert_bool(_placed().has(_grid.cell_at_screen(camera, _middle))).is_true()
	assert_bool(_placed().has(_grid.cell_at_screen(camera, _beside))).is_true()
	_hud.undo_requested.emit()
	assert_bool(_placed().is_empty()).is_true()


func test_the_mouse_draws_nothing_once_the_button_is_up() -> void:
	_press(_middle)
	_release(_middle)
	_move(_beside)

	assert_int(_placed().size()).is_equal(1)


## The button can go up where the window does not see it.
func test_a_drag_ends_when_the_mouse_comes_back_with_the_button_up() -> void:
	_press(_middle)
	_move(_beside, false)

	assert_int(_placed().size()).is_equal(1)


func test_with_shift_the_mouse_erases() -> void:
	_press(_middle)
	_release(_middle)

	_press(_middle, true)

	assert_bool(_placed().is_empty()).is_true()


func test_esc_calls_off_a_drag_that_erases_with_shift_held() -> void:
	_press(_middle)
	_release(_middle)
	_press(_middle, true)

	_key(KEY_ESCAPE, true, true)

	assert_int(_placed().size()).is_equal(1)


func test_undo_in_the_middle_of_a_drag_ends_it() -> void:
	_press(_middle)
	_hud.undo_requested.emit()
	_move(_beside)

	assert_bool(_placed().is_empty()).is_true()


func test_a_drag_is_called_off_when_the_editor_loses_the_focus() -> void:
	_press(_middle)

	_loop.has_focus = false

	assert_bool(_placed().is_empty()).is_true()


func test_the_mark_follows_the_level_and_the_layer_while_the_mouse_is_still() -> void:
	var mark: MeshInstance3D = _grid.get_node("%Highlight")
	_move(_middle, false)
	var free: Color = _outline(mark)
	_press(_middle)
	_release(_middle)

	_hud.undo_requested.emit()
	assert_that(_outline(mark)).is_equal(free)

	_hud.get_layers().layer_add_requested.emit(true)
	var height: float = LevelEditorView.TILES.grid.height_step
	assert_float(mark.position.y).is_greater_equal(height)


func test_the_cell_under_the_mouse_is_marked_in_the_colour_of_what_is_there() -> void:
	var mark: MeshInstance3D = _grid.get_node("%Highlight")
	_move(_middle, false)
	var free: Color = _outline(mark)

	_press(_middle)

	assert_bool(mark.visible).is_true()
	assert_that(_outline(mark)).is_not_equal(free)


func test_r_turns_the_tile_and_lights_its_key_while_it_is_held() -> void:
	_key(KEY_R)
	assert_int(_tiles.status.quarter_turns).is_equal(1)
	assert_array(_tiles.held_actions).is_equal([LevelEditorController.TURN])

	_key(KEY_R, false)
	assert_int(_tiles.status.quarter_turns).is_equal(1)
	assert_array(_tiles.held_actions).is_empty()


func test_the_pictures_of_the_tiles_are_drawn_again_in_another_biome() -> void:
	var picture: LevelEditorTilePreview = _tiles.get_preview(0)
	var picked: LevelEditorTilePreview = _tiles.get_picked().get_node("%Preview")
	var before: Array[HoleBuild] = [picture.get_build(), picked.get_build()]

	_hud.biome_changed.emit(BiomeConfig.new())

	assert_object(picture.get_build()).is_not_same(before[0])
	assert_object(picked.get_build()).is_not_same(before[1])


func test_t_opens_the_tiles_and_puts_them_away() -> void:
	_key(KEY_T)
	assert_bool(_tiles.status.is_open).is_true()

	_key(KEY_T)
	assert_bool(_tiles.status.is_open).is_false()


func test_esc_calls_the_drag_off_before_it_puts_the_tiles_away() -> void:
	_key(KEY_T)
	_press(_middle)

	_key(KEY_ESCAPE)
	assert_bool(_placed().is_empty()).is_true()
	assert_bool(_tiles.status.is_open).is_true()

	_key(KEY_ESCAPE)
	assert_bool(_tiles.status.is_open).is_false()


func _placed() -> Dictionary[Vector2i, HoleTile]:
	return _tabs.get_shown().hole.layers[0].tiles


func _outline(mark: MeshInstance3D) -> Color:
	return (mark.material_override as ShaderMaterial).get_shader_parameter(&"outline_color")


func _press(at: Vector2, has_shift: bool = false) -> void:
	_button(at, true, has_shift)


func _release(at: Vector2) -> void:
	_button(at, false, false)


func _button(at: Vector2, is_pressed: bool, has_shift: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = is_pressed
	button.shift_pressed = has_shift
	button.position = at
	get_viewport().push_input(button, true)


func _move(to: Vector2, is_pressed: bool = true) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = to
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if is_pressed else 0
	get_viewport().push_input(motion, true)


func _key(keycode: Key, is_pressed: bool = true, has_shift: bool = false) -> void:
	# A new level waits for its name: the keys are for the level once it is not typed.
	get_viewport().gui_release_focus()
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = is_pressed
	key.shift_pressed = has_shift
	get_viewport().push_input(key)
