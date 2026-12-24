extends GdUnitTestSuite
## LevelEditorMoveTool: a drag slides every tile and every cell without ground by whole
## cells, as one step; Shift keeps one axis; Centre puts the level in the middle.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

var _session: LevelEditorSession
var _tool: LevelEditorMoveTool


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_tool = LevelEditorMoveTool.new(_session)
	var level: LevelData = _session.level
	level.layers.append(LevelLayer.new())
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee", 1, GridSide.WEST))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	level.set_tile(1, Vector2i(3, 0), LevelTile.new(&"cup"))
	level.set_ground(Vector2i(1, 0), false)


func test_its_pointer_is_four_arrows() -> void:
	assert_int(_tool.pointer_shape).is_equal(Input.CURSOR_MOVE)


func test_a_drag_slides_every_layer_and_the_ground_as_one_step() -> void:
	_session.level.ramps.append(
		LevelRamp.new(
			LevelRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.NORTH),
			LevelRampEnd.new(1, Rect2i(3, 0, 1, 1), GridSide.NORTH)
		)
	)
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(1.0, 5.0), false)
	_tool.drag(Vector2(1.0, 2.0), false)
	_tool.release()

	var level: LevelData = _session.level
	assert_bool(level.tile_at(0, Vector2i(1, 2)).equals(LevelTile.new(&"tee", 1, 8))).is_true()
	assert_str(level.tile_at(0, Vector2i(2, 2)).tile).is_equal("floor")
	assert_str(level.tile_at(1, Vector2i(4, 2)).tile).is_equal("cup")
	assert_int(level.layers[0].tiles.size()).is_equal(2)
	assert_bool(level.has_ground(Vector2i(2, 2))).is_false()
	assert_bool(level.has_ground(Vector2i(1, 0))).is_true()
	# A ramp goes with the tiles it joins.
	assert_that(level.ramps[0].from.cells.position).is_equal(Vector2i(2, 2))
	assert_that(level.ramps[0].to.cells.position).is_equal(Vector2i(4, 2))
	_session.undo()
	assert_that(level.ramps[0].from.cells.position).is_equal(Vector2i(1, 0))
	assert_str(level.tile_at(0, Vector2i(0, 0)).tile).is_equal("tee")
	assert_bool(level.has_ground(Vector2i(1, 0))).is_false()
	assert_bool(_session.history.can_undo()).is_false()


func test_a_slide_over_its_own_tiles_loses_none() -> void:
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(1.0, 0.0), false)
	_tool.release()

	assert_str(_session.level.tile_at(0, Vector2i(1, 0)).tile).is_equal("tee")
	assert_str(_session.level.tile_at(0, Vector2i(2, 0)).tile).is_equal("floor")


func test_with_shift_the_level_slides_along_one_axis() -> void:
	assert_vector(LevelEditorMoveTool.slide(Vector2i(1, 1), Vector2i(4, 3), false)).is_equal(
		Vector2i(3, 2)
	)
	assert_vector(LevelEditorMoveTool.slide(Vector2i(1, 1), Vector2i(4, 3), true)).is_equal(
		Vector2i(3, 0)
	)
	assert_vector(LevelEditorMoveTool.slide(Vector2i(1, 1), Vector2i(2, -4), true)).is_equal(
		Vector2i(0, -5)
	)


func test_a_drag_with_shift_keeps_the_axis_it_first_took() -> void:
	_tool.press(Vector2.ZERO, true)
	_tool.drag(Vector2(2.0, 1.0), true)
	# Further down than across now: the level still slides across only.
	_tool.drag(Vector2(2.0, 5.0), true)
	_tool.release()

	assert_object(_session.level.tile_at(0, Vector2i(2, 0))).is_not_null()
	assert_object(_session.level.tile_at(1, Vector2i(5, 0))).is_not_null()


func test_a_tile_covers_one_cell_or_every_cell_of_its_shape() -> void:
	(
		assert_array(
			LevelEditorMoveTool.covered_cells(
				LevelTile.new(&"no_such_tile"), Vector2i(2, 3), TILESET
			)
		)
		. is_equal([Vector2i(2, 3)])
	)
	(
		assert_int(
			(
				LevelEditorMoveTool
				. covered_cells(LevelTile.new(&"ramp_long"), Vector2i.ZERO, TILESET)
				. size()
			)
		)
		. is_greater(1)
	)


func test_a_drag_back_to_where_it_started_changes_nothing() -> void:
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(2.0, 0.0), false)
	_tool.drag(Vector2(0.0, 0.0), false)
	_tool.release()

	assert_bool(_session.history.can_undo()).is_false()


func test_centre_puts_the_middle_of_the_tiles_on_the_middle_cell() -> void:
	_session.level.set_tile(0, Vector2i(6, 4), LevelTile.new(&"ramp_long"))

	assert_vector(LevelEditorMoveTool.centre_offset(_session.level, TILESET)).is_equal(
		Vector2i(-3, -2)
	)
	_tool.centre()

	assert_str(_session.level.tile_at(0, Vector2i(-3, -2)).tile).is_equal("tee")
	assert_str(_session.history.undo_label()).is_equal("Centre level")
	assert_vector(LevelEditorMoveTool.centre_offset(_session.level, TILESET)).is_equal(
		Vector2i.ZERO
	)
	assert_vector(LevelEditorMoveTool.centre_offset(LevelData.new(), TILESET)).is_equal(
		Vector2i.ZERO
	)


func test_without_a_view_no_tile_is_marked_and_the_note_counts_tiles() -> void:
	assert_array(_tool.marked_cells()).is_empty()
	assert_bool(_tool.are_marks_wrong).is_true()
	assert_str(_tool.get_mark_note(1)).is_equal("1 tile is outside the phone")
	assert_str(_tool.get_mark_note(4)).is_equal("4 tiles are outside the phone")


func test_its_option_centres_the_level() -> void:
	var host: VBoxContainer = auto_free(VBoxContainer.new())
	_tool.add_options(host)

	(host.get_node("Centre") as BaseButton).pressed.emit()

	assert_str(_session.history.undo_label()).is_equal("Centre level")
