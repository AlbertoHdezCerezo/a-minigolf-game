extends GdUnitTestSuite
## LevelEditorDrawTileTool: a press or a drag places the picked tile, turned, on every cell it
## passes, or removes what is there. Tiles of several cells take the place of all they cover,
## and are found by any of their cells. A drag is one step, or none when it is called off.
## EDIT-06, EDIT-08, EDIT-19.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
## A tile of two cells, along its east.
const LONG: StringName = &"ramp_long"

var _tool: LevelEditorDrawTileTool
var _tab: LevelEditorTabData


func before_test() -> void:
	_tool = LevelEditorDrawTileTool.new(LIBRARY)
	_tab = LevelEditorTabData.new()
	_tab.hole.add_layer(1)
	_tab = LevelEditorTabData.new(_tab.hole)
	_tab.active_layer = 1


func test_a_press_places_the_picked_tile_turned_on_the_layer_edited() -> void:
	_tool.status.picked_id = &"tee"
	_tool.turn()

	_click(Vector2i(2, 3))

	var placed: HoleTile = _tab.hole.tile_at(1, Vector2i(2, 3))
	assert_bool(placed.equals(HoleTile.new(&"tee", 1))).is_true()
	assert_array(_cells(0)).is_empty()


func test_four_turns_bring_the_tile_back() -> void:
	for turn: int in GridSide.TURNS:
		_tool.turn()

	assert_int(_tool.status.quarter_turns).is_equal(0)


func test_a_press_replaces_the_tile_there() -> void:
	_click(Vector2i.ZERO)
	_tool.status.picked_id = &"cup"

	_click(Vector2i.ZERO)

	assert_str(_tab.hole.tile_at(1, Vector2i.ZERO).tile).is_equal(&"cup")


func test_a_tile_a_full_level_does_not_take_leaves_what_it_would_cover() -> void:
	for index: int in HoleFormat.MAX_TILES:
		_tab.hole.set_tile(1, Vector2i(1 + index % 100, index / 100), HoleTile.new(&"floor"))
	_tool.status.picked_id = LONG

	_click(Vector2i.ZERO)

	assert_object(_tab.hole.tile_at(1, Vector2i.ZERO)).is_null()
	assert_object(_tab.hole.tile_at(1, Vector2i(1, 0))).is_not_null()


func test_a_fast_drag_leaves_no_gap() -> void:
	_tool.press(_tab, Vector2i.ZERO, false)
	_tool.drag(Vector2i(3, 0), false)
	_tool.drag(Vector2i(3, -2), false)

	assert_array(_cells()).contains_exactly_in_any_order(
		[
			Vector2i(0, 0),
			Vector2i(1, 0),
			Vector2i(2, 0),
			Vector2i(3, 0),
			Vector2i(3, -1),
			Vector2i(3, -2)
		]
	)


func test_a_whole_drag_is_one_step_known_as_placing_tiles() -> void:
	_tool.press(_tab, Vector2i.ZERO, false)
	_tool.drag(Vector2i(3, 0), false)
	_tool.release()

	assert_str(_tab.history.command_to_undo().name).is_equal("place_tile")
	_tab.history.undo()
	assert_array(_cells()).is_empty()


func test_a_drag_called_off_leaves_the_level_as_it_was_and_no_step() -> void:
	_tool.press(_tab, Vector2i.ZERO, false)
	_tool.drag(Vector2i(3, 0), false)

	_tool.cancel()
	_tool.drag(Vector2i(5, 0), false)

	assert_array(_cells()).is_empty()
	assert_object(_tab.history.command_to_undo()).is_null()
	assert_object(_tab.history.command_to_redo()).is_null()


func test_erasing_removes_what_the_drag_passes() -> void:
	_draw_row(4)

	_tool.press(_tab, Vector2i(1, 0), true)
	_tool.drag(Vector2i(2, 0), true)
	_tool.release()

	assert_array(_cells()).contains_exactly_in_any_order([Vector2i(0, 0), Vector2i(3, 0)])


func test_shift_pressed_in_the_middle_of_a_drag_erases_from_there() -> void:
	_tool.press(_tab, Vector2i.ZERO, false)
	_tool.drag(Vector2i.ZERO, true)

	assert_array(_cells()).is_empty()


func test_a_cell_erased_in_a_drag_can_be_drawn_again_in_it() -> void:
	_tool.press(_tab, Vector2i.ZERO, false)
	_tool.drag(Vector2i.ZERO, true)
	_tool.drag(Vector2i.ZERO, false)

	assert_array(_cells()).is_equal([Vector2i.ZERO])


func test_a_drag_never_let_go_is_a_step_apart_from_the_next() -> void:
	_tool.press(_tab, Vector2i.ZERO, false)
	_click(Vector2i(4, 0))

	_tab.history.undo()

	assert_array(_cells()).is_equal([Vector2i.ZERO])


func test_a_long_tile_takes_the_place_of_all_it_covers() -> void:
	_draw_row(3)
	_tool.status.picked_id = LONG

	_click(Vector2i.ZERO)

	assert_array(_cells()).contains_exactly_in_any_order([Vector2i(0, 0), Vector2i(2, 0)])
	assert_str(_tab.history.command_to_undo().name).is_equal("place_tile")


func test_a_long_tile_goes_when_another_is_placed_on_its_far_cell() -> void:
	_tool.status.picked_id = LONG
	_click(Vector2i.ZERO)
	_tool.status.picked_id = &"floor"

	_click(Vector2i(1, 0))

	assert_array(_cells()).is_equal([Vector2i(1, 0)])


func test_a_long_tile_is_erased_and_found_by_its_far_cell() -> void:
	_tool.status.picked_id = LONG
	_tool.turn()
	_click(Vector2i.ZERO)

	assert_str(_tool.tile_over(_tab, Vector2i(0, 1)).tile.id).is_equal(LONG)
	assert_object(_tool.tile_over(_tab, Vector2i(1, 0))).is_null()

	_tool.press(_tab, Vector2i(0, 1), true)

	assert_array(_cells()).is_empty()


func test_a_tile_the_library_does_not_have_is_found_on_its_cell() -> void:
	_tab.hole.set_tile(_tab.active_layer, Vector2i(2, 0), HoleTile.new(&"gone"))

	assert_array(_tool.tile_over(_tab, Vector2i(2, 0)).cells).is_equal([Vector2i(2, 0)])


func test_a_drag_with_a_long_tile_puts_them_end_to_end() -> void:
	_tool.status.picked_id = LONG

	_tool.press(_tab, Vector2i.ZERO, false)
	_tool.drag(Vector2i(4, 0), false)

	assert_array(_cells()).contains_exactly_in_any_order(
		[Vector2i(0, 0), Vector2i(2, 0), Vector2i(4, 0)]
	)


func _click(cell: Vector2i) -> void:
	_tool.press(_tab, cell, false)
	_tool.release()


## Floors along the east, from the origin.
func _draw_row(count: int) -> void:
	_tool.press(_tab, Vector2i.ZERO, false)
	_tool.drag(Vector2i(count - 1, 0), false)
	_tool.release()


func _cells(layer: int = 1) -> Array[Vector2i]:
	return _tab.hole.layers[layer].tiles.keys()
