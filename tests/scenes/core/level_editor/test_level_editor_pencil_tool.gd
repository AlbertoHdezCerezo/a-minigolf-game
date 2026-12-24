extends GdUnitTestSuite
## LevelEditorPencilTool: the picker's filter, a click that places, replaces or removes one
## tile in its turn and wall variant, the Edges mode that switches the wall of an edge, and
## the picker that picks, filters, turns and keeps the favourites.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
## The favourites go to a file of the test's own, never to the person's.
const DIRECTORY: String = "user://test_level_editor_pencil_tool"
const FAVOURITES: String = DIRECTORY + "/favourite_tiles.json"

var _session: LevelEditorSession
var _tool: LevelEditorPencilTool


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_tool = LevelEditorPencilTool.new(_session)
	_tool.favourites = LevelEditorFavourites.new(FAVOURITES)


func after_test() -> void:
	if DirAccess.dir_exists_absolute(DIRECTORY):
		for file: String in DirAccess.get_files_at(DIRECTORY):
			DirAccess.remove_absolute(DIRECTORY.path_join(file))
		DirAccess.remove_absolute(DIRECTORY)


func test_the_picker_shows_the_tiles_whose_name_id_or_kind_holds_the_search(
	text: String,
	kind: int,
	ids: Array,
	_test_parameters := [
		["ramp", -1, [&"ramp_1", &"ramp_2", &"ramp_long"]],
		["  LONG ", -1, [&"ramp_long"]],
		["bumper_post", -1, [&"bumper_post"]],
		["floors", -1, [&"floor", &"tee", &"cup"]],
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


func test_the_erase_option_removes_without_shift() -> void:
	_session.level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"floor"))
	_session.level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	_tool.is_erasing = true

	_tool.press(Vector2.ZERO, false)
	_tool.drag(Vector2(1.0, 0.0), false)
	_tool.release()

	assert_int(_session.level.layers[0].tiles.size()).is_equal(0)
	assert_str(_session.history.undo_label()).is_equal("Remove tiles")


func test_a_search_looks_in_every_kind_and_picking_a_kind_ends_it() -> void:
	var picker: LevelEditorTilePicker = _open_picker()
	picker.kind_picked.emit(CourseTile.Kind.FLAT)
	assert_array(_shown(picker)).is_equal(["floor", "tee", "cup"])

	picker.search_changed.emit("ramp")
	assert_array(_shown(picker)).is_equal(["ramp_1", "ramp_2", "ramp_long"])

	picker.kind_picked.emit(CourseTile.Kind.OBSTACLE)
	assert_str(_tool.search).is_equal("")
	assert_str((picker.find_child("Search", true, false) as LineEdit).text).is_equal("")
	assert_array(_shown(picker)).is_equal(["gate", "funnel", "narrow_hall", "bumper_post"])


func test_the_picker_picks_turns_and_sets_the_walls_and_the_way_of_the_pencil() -> void:
	var picker: LevelEditorTilePicker = _open_picker()

	picker.get_tile_buttons()[4].button.pressed.emit()
	assert_str(_tool.tile_id).is_equal("ramp_2")
	assert_bool(picker.get_tile_buttons()[4].is_picked).is_true()
	assert_object(picker.find_child("Variant Right wall", true, false)).is_not_null()

	picker.variant_picked.emit("Lane")
	picker.turn_requested.emit()
	picker.erasing_picked.emit(true)
	picker.edges_toggled.emit(true)

	assert_str(_tool.variant).is_equal("Lane")
	assert_int(_tool.turns).is_equal(1)
	assert_bool(_tool.is_erasing).is_true()
	assert_bool(_tool.is_edge_mode).is_true()
	assert_bool((picker.find_child("Erase", true, false) as BaseButton).button_pressed).is_true()


func test_a_star_keeps_the_tile_among_the_favourites_for_the_next_time() -> void:
	var picker: LevelEditorTilePicker = _open_picker()
	assert_array(picker.get_favourite_buttons().map(_name_of)).is_equal(
		["floor", "tee", "cup", "ramp_1"]
	)

	picker.get_tile_buttons()[7].star.pressed.emit()
	picker.favourite_toggled.emit(&"floor")

	assert_array(picker.get_favourite_buttons().map(_name_of)).is_equal(
		["tee", "cup", "ramp_1", "gate"]
	)
	assert_bool(picker.get_tile_buttons()[7].is_favourite).is_true()
	assert_bool(LevelEditorFavourites.new(FAVOURITES).has(&"gate")).is_true()
	assert_bool(LevelEditorFavourites.new(FAVOURITES).has(&"floor")).is_false()


func test_the_pictures_of_one_picker_are_kept_for_the_next() -> void:
	var first: LevelEditorTilePicker = _open_picker()
	var kept := ImageTexture.new()
	first.thumbnails.pictures["floor 0"] = kept

	var second: LevelEditorTilePicker = _open_picker()

	assert_object(second.thumbnails.texture_of(&"floor", 0)).is_same(kept)


func _open_picker() -> LevelEditorTilePicker:
	var host: VBoxContainer = auto_free(VBoxContainer.new())
	add_child(host)
	_tool.add_options(host)
	return host.get_node("TilePicker")


func _tile(cell: Vector2i) -> LevelTile:
	return _session.level.tile_at(0, cell)


func _shown(picker: LevelEditorTilePicker) -> Array:
	return picker.get_tile_buttons().map(_name_of)


func _name_of(tile: LevelEditorTileButton) -> String:
	return String(tile.name)
