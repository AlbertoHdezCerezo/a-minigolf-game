extends GdUnitTestSuite
## LevelEditorTool, through the Area tool: the grid helpers every tool shares, and a gesture
## that is kept on release and called off on cancel.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

var _session: LevelEditorSession
var _tool: LevelEditorTool


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_tool = LevelEditorAreaTool.new(_session)


func test_a_point_of_the_grid_belongs_to_the_cell_whose_middle_is_nearest() -> void:
	assert_vector(LevelEditorTool.cell_of(Vector2(2.4, -1.4))).is_equal(Vector2i(2, -1))
	assert_vector(LevelEditorTool.cell_of(Vector2(2.6, -1.6))).is_equal(Vector2i(3, -2))


func test_the_area_between_two_cells_holds_both_whichever_comes_first() -> void:
	var area: Rect2i = LevelEditorTool.area_between(Vector2i(3, 1), Vector2i(1, -2))

	assert_vector(area.position).is_equal(Vector2i(1, -2))
	assert_vector(area.size).is_equal(Vector2i(3, 4))


func test_a_tool_erases_with_shift_or_with_its_erase_option() -> void:
	assert_bool(_tool.erases(false)).is_false()
	assert_bool(_tool.erases(true)).is_true()

	_tool.is_erasing = true

	assert_bool(_tool.erases(false)).is_true()


func test_the_draw_and_erase_pills_show_which_is_on_and_erase_is_red() -> void:
	var host: VBoxContainer = auto_free(VBoxContainer.new())
	_tool.is_erasing = true

	_tool.add_mode_options(host)

	var draw: LevelEditorButton = host.get_node("Draw")
	var erase: LevelEditorButton = host.get_node("Erase")
	assert_bool(draw.button_pressed).is_false()
	assert_bool(erase.button_pressed).is_true()
	assert_str(erase.key_hint).is_equal("Shift")
	assert_bool(erase.on_color.is_equal_approx(LevelEditorLook.REMOVE)).is_true()
	assert_bool(_tool.has_picker).is_false()


func test_a_tool_shows_a_cross_where_a_press_draws() -> void:
	assert_int(_tool.pointer_shape).is_equal(Input.CURSOR_CROSS)


func test_a_tool_without_a_piece_to_turn_or_edges_ignores_both() -> void:
	_tool.rotate()

	assert_int(_tool.edge_under(Vector2(0.4, 0.0))).is_equal(0)
	assert_array(_tool.marked_cells()).is_empty()
	assert_bool(_tool.are_marks_wrong).is_false()
	assert_int(_tool.mark_note_place).is_equal(LevelEditorOverlay.NotePlace.BESIDE)
	assert_str(_tool.get_mark_note(3)).is_empty()
	# Nor does it show anything of its own under a pointer that only moves.
	assert_bool(_tool.hover(Vector2(0.4, 0.0), false)).is_false()
	assert_int(_tool.guide_edges.size() + _tool.guide_strong_edges.size()).is_equal(0)
	assert_array(_tool.guide_outlines).is_empty()
	assert_array(_tool.guide_areas + _tool.guide_faint_areas).is_empty()
	assert_int(_tool.guide_remove_at.size()).is_equal(0)
	assert_object(_tool.preview).is_null()
	assert_object(_tool.floating).is_null()


func test_a_gesture_is_kept_on_release_as_one_step_of_undo() -> void:
	_tool.press(Vector2.ZERO, false)
	_tool.drag(Vector2(2.0, 0.0), false)
	# Esc would call the drag off; the release keeps it, and then Esc is not for the tool.
	_tool.release()

	assert_bool(_tool.back_out()).is_false()
	assert_int(_session.level.layers[0].tiles.size()).is_equal(3)
	_session.undo()
	assert_int(_session.level.layers[0].tiles.size()).is_equal(0)
	assert_bool(_session.history.can_undo()).is_false()


func test_the_cells_of_an_area_are_every_cell_inside_it() -> void:
	assert_array(LevelEditorTool.cells_of(Rect2i(1, 2, 2, 2))).is_equal(
		[Vector2i(1, 2), Vector2i(1, 3), Vector2i(2, 2), Vector2i(2, 3)]
	)
	assert_array(LevelEditorTool.cells_of(Rect2i())).is_empty()


func test_a_tool_says_what_its_button_shows() -> void:
	assert_str(_tool.label).is_equal("Area")
	assert_str(_tool.icon).is_equal(LevelEditorIcons.AREA)
	assert_str(_tool.hint).is_not_empty()


func test_a_move_inside_one_cell_changes_nothing_and_the_history_waits_for_the_drag() -> void:
	var changes: Array[bool] = []
	_tool.press(Vector2.ZERO, false)
	_tool.drag(Vector2(2.0, 0.0), false)
	_session.level_changed.connect(func() -> void: changes.append(true))

	_tool.drag(Vector2(2.2, 0.1), false)
	assert_int(changes.size()).is_equal(0)
	_tool.drag(Vector2(3.0, 0.0), false)
	assert_int(changes.size()).is_equal(1)

	assert_bool(_session.undo()).is_false()
	_tool.release()
	assert_bool(_session.undo()).is_true()
	assert_int(_session.level.layers[0].tiles.size()).is_equal(0)


func test_a_gesture_called_off_leaves_the_level_as_it_was() -> void:
	_tool.press(Vector2.ZERO, false)
	_tool.drag(Vector2(2.0, 0.0), false)

	_tool.cancel()
	_tool.release()

	assert_int(_session.level.layers[0].tiles.size()).is_equal(0)
	assert_bool(_session.history.can_undo()).is_false()
