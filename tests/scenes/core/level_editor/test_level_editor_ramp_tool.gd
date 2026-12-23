extends GdUnitTestSuite
## LevelEditorRampTool: a drag from a tile places the picked ramp on the next cell, rising
## the way of the drag; Shift and a click remove a ramp.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

var _session: LevelEditorSession
var _tool: LevelEditorRampTool


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_tool = LevelEditorRampTool.new(_session)


func test_a_ramp_is_turned_to_climb_the_way_of_the_drag(
	to: Vector2i,
	direction: Vector2i,
	turns: int,
	_test_parameters := [
		[Vector2i(3, 0), Vector2i.RIGHT, 0],
		[Vector2i(1, 4), Vector2i.DOWN, 1],
		[Vector2i(-2, 1), Vector2i.LEFT, 2],
		[Vector2i(0, -1), Vector2i.UP, 3],
	]
) -> void:
	assert_vector(LevelEditorRampTool.direction_of(Vector2i.ZERO, to)).is_equal(direction)
	assert_int(LevelEditorRampTool.turns_towards(direction)).is_equal(turns)


func test_a_drag_that_stays_on_its_cell_points_nowhere_and_places_nothing() -> void:
	_tool.press(Vector2.ZERO, false)
	_tool.drag(Vector2(0.3, 0.2), false)
	_tool.release()

	assert_vector(LevelEditorRampTool.direction_of(Vector2i(2, 2), Vector2i(2, 2))).is_equal(
		Vector2i.ZERO
	)
	assert_int(_session.level.layers[0].tiles.size()).is_equal(0)
	assert_bool(_session.history.can_undo()).is_false()


func test_a_drag_places_the_ramp_on_the_next_cell_rising_that_way_with_its_walls() -> void:
	_tool.press(Vector2(2.0, 2.0), false)
	_tool.drag(Vector2(2.0, 0.0), false)
	_tool.release()

	var ramp: LevelTile = _session.level.tile_at(0, Vector2i(2, 1))
	assert_str(ramp.tile).is_equal("ramp_1")
	assert_int(ramp.turns).is_equal(3)
	assert_int(ramp.walls).is_equal(GridSide.EAST | GridSide.WEST)
	assert_str(_session.history.undo_label()).is_equal("Place ramp")


func test_the_ramp_follows_the_drag_until_the_pointer_goes_up() -> void:
	_tool.press(Vector2.ZERO, false)
	_tool.drag(Vector2(0.0, 2.0), false)
	_tool.drag(Vector2(2.0, 0.0), false)
	_tool.release()

	assert_int(_session.level.layers[0].tiles.size()).is_equal(1)
	assert_int(_session.level.tile_at(0, Vector2i(1, 0)).turns).is_equal(0)
	_session.undo()
	assert_int(_session.level.layers[0].tiles.size()).is_equal(0)


func test_the_picked_ramp_is_the_one_placed_and_walls_can_be_left_out() -> void:
	_tool.ramp_id = &"ramp_long"
	_tool.has_walls = false

	_tool.press(Vector2.ZERO, false)
	_tool.drag(Vector2(-1.0, 0.0), false)
	_tool.release()

	var ramp: LevelTile = _session.level.tile_at(0, Vector2i(-1, 0))
	assert_str(ramp.tile).is_equal("ramp_long")
	assert_int(ramp.turns).is_equal(2)
	assert_int(ramp.walls).is_equal(0)


func test_shift_and_a_click_remove_the_ramp_under_the_pointer_whichever_cell_of_it() -> void:
	_session.level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"ramp_long", 1))
	_session.level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"floor"))

	_tool.press(Vector2(0.0, 0.0), true)
	assert_int(_session.level.layers[0].tiles.size()).is_equal(2)

	_tool.press(Vector2(1.0, 1.0), true)

	assert_object(_session.level.tile_at(0, Vector2i(1, 0))).is_null()
	assert_object(_session.level.tile_at(0, Vector2i(0, 0))).is_not_null()
	assert_str(_session.history.undo_label()).is_equal("Remove ramp")


func test_the_ramps_come_from_the_tileset_and_the_options_pick_one() -> void:
	var host: VBoxContainer = auto_free(VBoxContainer.new())
	_tool.add_options(host)

	(host.get_node("Ramps/ramp_2") as Button).pressed.emit()
	(host.get_node("Walls") as Button).button_pressed = false

	assert_int(LevelEditorRampTool.ramps_of(TILESET).size()).is_equal(3)
	assert_str(_tool.ramp_id).is_equal("ramp_2")
	assert_bool(_tool.has_walls).is_false()
