extends GdUnitTestSuite
## LevelEditorPencilTool: the picker's filter, a click that places, replaces or removes one
## tile in its turn and wall variant, and the Edges mode that switches the wall of an edge.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

var _session: LevelEditorSession
var _tool: LevelEditorPencilTool


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_tool = LevelEditorPencilTool.new(_session)


func test_the_picker_shows_the_tiles_whose_name_or_id_holds_the_search(
	text: String,
	kind: int,
	ids: Array,
	_test_parameters := [
		["ramp", -1, [&"ramp_1", &"ramp_2", &"ramp_long"]],
		["  LONG ", -1, [&"ramp_long"]],
		["bumper_post", -1, [&"bumper_post"]],
		["", CourseTile.Kind.TURN, [&"bank_corner"]],
		["cup", CourseTile.Kind.RAMP, []],
		["no such tile", -1, []],
	]
) -> void:
	var found: Array = LevelEditorPencilTool.matching(TILESET, text, kind).map(
		func(tile: CourseTile) -> StringName: return tile.id
	)

	assert_array(found).is_equal(ids)


func test_without_a_search_the_picker_shows_the_whole_tileset() -> void:
	assert_int(LevelEditorPencilTool.matching(TILESET, "").size()).is_equal(TILESET.tiles.size())


func test_the_nearest_side_of_a_cell_is_the_one_the_point_leans_to() -> void:
	assert_int(LevelEditorPencilTool.nearest_side(Vector2(2.4, 1.1))).is_equal(GridSide.EAST)
	assert_int(LevelEditorPencilTool.nearest_side(Vector2(1.7, 1.1))).is_equal(GridSide.WEST)
	assert_int(LevelEditorPencilTool.nearest_side(Vector2(2.1, 0.6))).is_equal(GridSide.NORTH)
	assert_int(LevelEditorPencilTool.nearest_side(Vector2(2.1, 1.4))).is_equal(GridSide.SOUTH)


func test_a_click_places_the_picked_tile_and_a_drag_one_on_each_cell() -> void:
	_tool.pick(&"cup")

	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(1.0, 0.0), false)
	_tool.drag(Vector2(1.0, 1.0), false)
	_tool.release()

	assert_int(_session.level.layers[0].tiles.size()).is_equal(3)
	assert_str(_tile(Vector2i(1, 1)).tile).is_equal("cup")
	_session.undo()
	assert_int(_session.level.layers[0].tiles.size()).is_equal(0)


func test_a_fast_stroke_leaves_no_gap() -> void:
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(4.0, 0.0), false)
	_tool.release()

	assert_int(_session.level.layers[0].tiles.size()).is_equal(5)
	assert_object(_tile(Vector2i(2, 0))).is_not_null()


func test_a_click_replaces_the_tile_under_it() -> void:
	_session.level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	_tool.pick(&"tee")

	_tool.press(Vector2.ZERO, false)
	_tool.release()

	assert_bool(_tile(Vector2i.ZERO).equals(LevelTile.new(&"tee"))).is_true()


func test_shift_removes_the_tile_under_the_pointer() -> void:
	_session.level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"floor"))

	_tool.press(Vector2.ZERO, true)
	_tool.release()

	assert_object(_tile(Vector2i.ZERO)).is_null()
	assert_str(_session.history.undo_label()).is_equal("Remove tiles")


func test_the_tile_is_placed_in_its_turn_with_the_walls_of_its_variant_turned_too() -> void:
	_tool.pick(&"ramp_1")
	_tool.variant = "Lane"
	_tool.rotate()

	_tool.press(Vector2.ZERO, false)
	_tool.release()

	assert_int(_tile(Vector2i.ZERO).turns).is_equal(1)
	assert_int(_tile(Vector2i.ZERO).walls).is_equal(GridSide.EAST | GridSide.WEST)


func test_four_turns_come_back_to_the_start_and_a_new_tile_starts_open() -> void:
	_tool.variant = "Closed"
	for turn: int in GridSide.TURNS:
		_tool.rotate()

	_tool.pick(&"ramp_1")

	assert_int(_tool.turns).is_equal(0)
	assert_str(_tool.variant).is_equal("Open")
	assert_int(_tool.placed_tile().walls).is_equal(0)


func test_in_edges_mode_a_click_on_an_edge_switches_its_wall() -> void:
	_session.level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"floor"))
	_tool.is_edge_mode = true

	_tool.press(Vector2(0.4, 0.0), false)
	assert_int(_tile(Vector2i.ZERO).walls).is_equal(GridSide.EAST)
	assert_str(_session.history.undo_label()).is_equal("Switch wall")

	_tool.press(Vector2(0.4, 0.1), false)
	assert_int(_tile(Vector2i.ZERO).walls).is_equal(0)
	assert_int(_tool.edge_under(Vector2(0.4, 0.1))).is_equal(GridSide.EAST)


func test_a_wall_carried_by_the_neighbour_is_the_one_removed() -> void:
	_session.level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"floor"))
	_session.level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor", 0, GridSide.WEST))
	_tool.is_edge_mode = true

	_tool.press(Vector2(0.4, 0.0), false)

	assert_int(_tile(Vector2i(0, 0)).walls).is_equal(0)
	assert_int(_tile(Vector2i(1, 0)).walls).is_equal(0)


func test_an_edge_a_tile_can_not_wall_goes_to_its_neighbour_or_stays_open() -> void:
	# A ramp carries walls on its two long sides only: its low end, to the west, can not.
	_session.level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"ramp_1"))
	_session.level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"floor"))
	_tool.is_edge_mode = true

	_tool.press(Vector2(0.6, 0.0), false)
	_tool.press(Vector2(1.4, 0.0), false)

	assert_int(_tile(Vector2i(0, 0)).walls).is_equal(GridSide.EAST)
	assert_int(_tile(Vector2i(1, 0)).walls).is_equal(0)


func test_the_picker_picks_filters_and_turns() -> void:
	var host: VBoxContainer = auto_free(VBoxContainer.new())
	add_child(host)
	_tool.add_options(host)

	(host.get_node("Search") as LineEdit).text_changed.emit("ramp")
	assert_int(_shown(host).size()).is_equal(3)

	(host.get_node("Tiles/ramp_2") as Button).pressed.emit()
	assert_str(_tool.tile_id).is_equal("ramp_2")
	assert_bool((_shown(host)[1] as Button).button_pressed).is_true()
	assert_int((host.find_child("Variants", true, false) as OptionButton).item_count).is_equal(4)

	(host.find_child("Turn", true, false) as Button).pressed.emit()
	(host.find_child("Edges", true, false) as Button).button_pressed = true
	assert_int(_tool.turns).is_equal(1)
	assert_bool(_tool.is_edge_mode).is_true()


func _tile(cell: Vector2i) -> LevelTile:
	return _session.level.tile_at(0, cell)


func _shown(host: Control) -> Array[Node]:
	return host.get_node("Tiles").get_children().filter(
		func(child: Node) -> bool: return not child.is_queued_for_deletion()
	)
