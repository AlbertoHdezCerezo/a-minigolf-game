extends GdUnitTestSuite
## LevelEditorRampTool: tiles and a side on one layer, then on another, make a ramp, which
## shows before the click that adds it. Each ramp added or removed is one step. What is picked
## follows its layer and is let go when a ramp can no longer join it. EDIT-09, EDIT-19.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const DECK: Rect2i = Rect2i(0, 0, 2, 2)
## Just inside the east side of the low deck, and the west side of the high one.
const EAST: Vector2 = Vector2(1.4, 0.5)
const WEST: Vector2 = Vector2(5.6, 0.5)

var _tool: LevelEditorRampTool
var _tab: LevelEditorTabData


## Two decks of four tiles, the second four cells to the east and two layers up.
func before_test() -> void:
	_tool = LevelEditorRampTool.new(LIBRARY)
	var hole := HoleData.new()
	hole.add_layer(1)
	hole.add_layer(2)
	for x: int in 2:
		for y: int in 2:
			hole.set_tile(0, Vector2i(x, y), HoleTile.new(&"floor"))
			hole.set_tile(2, Vector2i(x + 6, y), HoleTile.new(&"floor"))
	_tab = LevelEditorTabData.new(hole)


func test_two_sides_on_two_layers_make_a_ramp_in_one_step() -> void:
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)
	_drag(Vector2.ZERO, Vector2(1.0, 1.0))
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_SIDE)
	_click(EAST)
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.END_TILES)
	_edit_layer(2)
	_drag(Vector2(6.0, 0.0), Vector2(7.0, 1.0))
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.END_SIDE)
	_click(WEST)

	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)
	assert_int(_tab.hole.ramps.size()).is_equal(1)
	var ramp: HoleRamp = _tab.hole.ramps[0]
	assert_bool(ramp.from.equals(HoleRampEnd.new(0, DECK, GridSide.EAST))).is_true()
	assert_bool(ramp.to.equals(HoleRampEnd.new(2, Rect2i(6, 0, 2, 2), GridSide.WEST))).is_true()
	assert_float(ramp.width).is_equal(2.0)
	_tab.history.undo()
	assert_array(_tab.hole.ramps).is_empty()
	assert_object(_tab.history.command_to_undo()).is_null()


func test_a_ramp_is_as_wide_as_the_shorter_side() -> void:
	_start_from_the_low_deck()
	_edit_layer(2)
	_click(Vector2(5.6, 0.0))

	assert_float(_tab.hole.ramps[0].width).is_equal(1.0)


func test_the_ramp_shows_before_the_click_from_the_side_nearest_the_pointer() -> void:
	_start_from_the_low_deck()
	assert_object(_tool.get_ramp()).is_null()
	_edit_layer(2)
	_drag(Vector2(6.0, 0.0), Vector2(7.0, 1.0))

	_tool.drag(WEST, false)
	assert_int(_tool.get_ramp().to.side).is_equal(GridSide.WEST)
	_tool.drag(Vector2(6.5, -0.6), false)
	assert_int(_tool.get_ramp().to.side).is_equal(GridSide.NORTH)
	assert_array(_tab.hole.ramps).is_empty()


func test_the_ramp_shown_right_after_the_drag_is_the_one_a_click_adds() -> void:
	_start_from_the_low_deck()
	_edit_layer(2)
	_drag(Vector2(6.0, 0.5), Vector2(7.3, 0.5))
	var shown: HoleRamp = _tool.get_ramp()

	_click(Vector2(7.3, 0.5))

	assert_int(shown.to.side).is_equal(GridSide.EAST)
	assert_bool(_tab.hole.ramps[0].equals(shown)).is_true()


func test_a_drag_picks_the_tiles_it_covers_and_not_the_empty_cells() -> void:
	_drag(Vector2(-2.0, -3.0), Vector2(1.0, 4.0))

	assert_that(_tool.tiles).is_equal(DECK)


func test_a_drag_over_no_tile_picks_nothing() -> void:
	_drag(Vector2(3.0, 3.0), Vector2(4.0, 4.0))

	assert_bool(_tool.is_drawing()).is_false()


func test_the_end_is_not_on_the_layer_the_ramp_starts_from() -> void:
	_start_from_the_low_deck()

	_drag(Vector2.ZERO, Vector2.ZERO)

	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.END_TILES)


func test_two_sides_further_apart_than_a_ramp_reaches_are_not_joined() -> void:
	var far: Vector2 = Vector2(HoleRampFormat.MAX_REACH + 3.0, 0.0)
	_tab.hole.set_tile(2, Vector2i(far), HoleTile.new(&"floor"))
	_start_from_the_low_deck()
	_edit_layer(2)

	_click(far + Vector2(0.4, 0.0))

	assert_array(_tab.hole.ramps).is_empty()
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.END_TILES)
	assert_int(_tool.get_problem()).is_equal(LevelEditorRampTool.Problem.TOO_FAR)


func test_a_press_that_erases_removes_the_ramp_under_the_pointer_in_one_step() -> void:
	_start_from_the_low_deck()
	_edit_layer(2)
	_drag(Vector2(6.0, 0.0), Vector2(7.0, 1.0))
	_click(WEST)

	_tool.press(_tab, Vector2(3.0, 0.5), true)
	assert_int(_tab.hole.ramps.size()).is_equal(1)
	_tool.ramp_to_remove = 0
	_tool.press(_tab, Vector2(3.0, 0.5), true)

	assert_array(_tab.hole.ramps).is_empty()
	_tab.history.undo()
	assert_int(_tab.hole.ramps.size()).is_equal(1)


func test_cancel_starts_the_ramp_over() -> void:
	_start_from_the_low_deck()

	_tool.cancel()

	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)
	assert_bool(_tool.is_drawing()).is_false()


func test_the_tiles_are_let_go_when_another_layer_is_edited() -> void:
	_drag(Vector2.ZERO, Vector2(1.0, 1.0))

	_edit_layer(2)

	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)


func test_the_start_follows_its_layer() -> void:
	_start_from_the_low_deck()

	_tab.history.run(LevelCommandLibrary.add_layer(0))
	_tool.follow(_tab, Vector2.INF)

	assert_int(_tool.start.layer).is_equal(1)


func test_the_start_is_let_go_when_its_side_is_no_longer_free() -> void:
	_start_from_the_low_deck()

	_tab.history.run(LevelCommandLibrary.place_tile(0, Vector2i(2, 0), HoleTile.new(&"floor")))
	_tool.follow(_tab, Vector2.INF)

	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)


func test_the_start_is_let_go_with_its_layer() -> void:
	_start_from_the_low_deck()

	_tab.history.run(LevelCommandLibrary.remove_layer(0))
	_tool.follow(_tab, Vector2.INF)

	assert_bool(_tool.is_drawing()).is_false()


func _start_from_the_low_deck() -> void:
	_drag(Vector2.ZERO, Vector2(1.0, 1.0))
	_click(EAST)


func _drag(from: Vector2, to: Vector2) -> void:
	_tool.press(_tab, from, false)
	_tool.drag(to, false)
	_tool.release()


func _click(at: Vector2) -> void:
	_tool.press(_tab, at, false)
	_tool.release()


func _edit_layer(layer: int) -> void:
	_tab.active_layer = layer
	_tool.follow(_tab, Vector2.INF)
