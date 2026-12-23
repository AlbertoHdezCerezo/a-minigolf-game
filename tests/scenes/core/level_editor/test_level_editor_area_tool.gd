extends GdUnitTestSuite
## LevelEditorAreaTool: a rectangle of floor with walls round its outside, on the active
## layer, shown while dragging; Shift erases; the tiles already there are kept.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

var _session: LevelEditorSession
var _tool: LevelEditorAreaTool


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_tool = LevelEditorAreaTool.new(_session)


func test_the_outside_of_a_rectangle_is_the_sides_of_its_cells_on_its_border() -> void:
	var area := Rect2i(0, 0, 3, 2)

	assert_int(LevelEditorAreaTool.outside_sides(area, Vector2i(0, 0))).is_equal(
		GridSide.NORTH | GridSide.WEST
	)
	assert_int(LevelEditorAreaTool.outside_sides(area, Vector2i(1, 0))).is_equal(GridSide.NORTH)
	assert_int(LevelEditorAreaTool.outside_sides(area, Vector2i(2, 1))).is_equal(
		GridSide.EAST | GridSide.SOUTH
	)
	assert_int(LevelEditorAreaTool.outside_sides(Rect2i(4, 4, 1, 1), Vector2i(4, 4))).is_equal(
		GridSide.EVERY_SIDE
	)


func test_a_drag_fills_its_rectangle_with_floor_walled_round_the_outside() -> void:
	_tool.press(Vector2(1.0, 1.0), false)
	_tool.drag(Vector2(3.0, 3.0), false)
	_tool.release()

	assert_int(_session.level.layers[0].tiles.size()).is_equal(9)
	assert_str(_tile(Vector2i(2, 2)).tile).is_equal("floor")
	assert_int(_tile(Vector2i(2, 2)).walls).is_equal(0)
	assert_int(_tile(Vector2i(1, 1)).walls).is_equal(GridSide.NORTH | GridSide.WEST)
	assert_int(_tile(Vector2i(3, 2)).walls).is_equal(GridSide.EAST)
	assert_str(_session.history.undo_label()).is_equal("Place area")


func test_the_rectangle_follows_the_pointer_while_it_is_down() -> void:
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(4.0, 4.0), false)
	assert_int(_session.level.layers[0].tiles.size()).is_equal(25)

	_tool.drag(Vector2(-1.0, 0.0), false)
	_tool.release()

	assert_int(_session.level.layers[0].tiles.size()).is_equal(2)
	assert_object(_tile(Vector2i(-1, 0))).is_not_null()
	_session.undo()
	_session.redo()
	assert_int(_session.level.layers[0].tiles.size()).is_equal(2)


func test_a_tile_already_there_is_kept_and_takes_the_walls_of_the_rectangle() -> void:
	_session.level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"cup", 2, GridSide.EVERY_SIDE))

	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(2.0, 0.0), false)
	_tool.release()

	assert_str(_tile(Vector2i(1, 0)).tile).is_equal("cup")
	assert_int(_tile(Vector2i(1, 0)).turns).is_equal(2)
	assert_int(_tile(Vector2i(1, 0)).walls).is_equal(GridSide.NORTH | GridSide.SOUTH)


func test_a_tile_on_the_border_takes_only_the_walls_it_can_have() -> void:
	_session.level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"ramp_1", 0, 0))

	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(1.0, 0.0), false)
	_tool.release()

	var ramp: CourseTile = TILESET.find(&"ramp_1")
	assert_int(_session.level.tile_at(0, Vector2i(0, 0)).walls).is_equal(
		(GridSide.NORTH | GridSide.SOUTH | GridSide.WEST) & ramp.wall_sides_at(0)
	)
	assert_int(_session.level.tile_at(0, Vector2i(0, 0)).walls & GridSide.WEST).is_equal(0)


func test_without_the_walls_option_no_wall_is_touched() -> void:
	_session.level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor", 0, GridSide.EAST))
	_tool.has_walls = false

	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(1.0, 0.0), false)
	_tool.release()

	assert_int(_tile(Vector2i(0, 0)).walls).is_equal(0)
	assert_int(_tile(Vector2i(1, 0)).walls).is_equal(GridSide.EAST)


func test_shift_erases_the_tiles_of_the_rectangle_as_one_step() -> void:
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(3.0, 0.0), false)
	_tool.release()

	_tool.press(Vector2(1.0, 0.0), true)
	_tool.drag(Vector2(2.0, 0.0), true)
	_tool.release()

	assert_int(_session.level.layers[0].tiles.size()).is_equal(2)
	assert_str(_session.history.undo_label()).is_equal("Erase area")
	_session.undo()
	assert_int(_session.level.layers[0].tiles.size()).is_equal(4)


func test_the_tool_works_on_the_active_layer() -> void:
	var edit: LevelEdit = _session.begin("Add layer")
	edit.add_layer(1)
	_session.commit(edit)
	_session.active_layer = 1

	_tool.press(Vector2.ZERO, false)
	_tool.release()

	assert_object(_session.level.tile_at(1, Vector2i.ZERO)).is_not_null()
	assert_object(_session.level.tile_at(0, Vector2i.ZERO)).is_null()


func test_its_option_switches_the_walls() -> void:
	var host: VBoxContainer = auto_free(VBoxContainer.new())
	_tool.add_options(host)

	(host.get_node("Walls") as BaseButton).button_pressed = false

	assert_bool(_tool.has_walls).is_false()


func test_the_block_of_a_drag_is_kept_with_its_size_while_the_pointer_is_down() -> void:
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(2.0, 1.0), false)

	assert_that(_tool.gesture_area).is_equal(Rect2i(0, 0, 3, 2))
	assert_str(_tool.gesture_note).is_equal("3 × 2")
	assert_bool(_tool.is_gesture_removing).is_false()

	_tool.drag(Vector2(1.0, 0.0), true)

	assert_str(_tool.gesture_note).is_equal("Remove 2 × 1")
	assert_bool(_tool.is_gesture_removing).is_true()

	_tool.release()

	assert_bool(_tool.gesture_area.has_area()).is_false()


func test_the_erase_option_erases_without_shift() -> void:
	var host: VBoxContainer = auto_free(VBoxContainer.new())
	_tool.add_options(host)
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.release()
	assert_object(_tile(Vector2i.ZERO)).is_not_null()

	(host.get_node("Erase") as BaseButton).pressed.emit()
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.release()

	assert_bool(_tool.is_erasing).is_true()
	assert_object(_tile(Vector2i.ZERO)).is_null()

	(host.get_node("Draw") as BaseButton).pressed.emit()
	assert_bool(_tool.is_erasing).is_false()


func _tile(cell: Vector2i) -> LevelTile:
	return _session.level.tile_at(0, cell)
