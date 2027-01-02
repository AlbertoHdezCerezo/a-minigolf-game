extends GdUnitTestSuite
## LevelEditorRampTool, what is under the pointer: the tile a click would pick with its nearest
## side, or why it would pick none, as the level is now. EDIT-09.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
## Just inside the east side of the low deck.
const EAST: Vector2 = Vector2(1.4, 0.5)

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


func test_a_click_picks_the_side_of_the_tile_under_the_pointer_at_once() -> void:
	_tool.follow(_tab, Vector2.INF)
	_tool.drag(Vector2(1.3, 0.0), false)
	assert_int(_tool.near_side).is_equal(GridSide.EAST)
	assert_bool(_tool.is_drawing()).is_false()

	_click(Vector2(1.3, 0.0))

	assert_bool(_tool.start.equals(HoleRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST))).is_true()


func test_it_says_why_a_click_would_pick_nothing() -> void:
	_tab.hole.set_tile(0, Vector2i(5, 5), HoleTile.new(&"ramp_1"))
	_tab.hole.set_tile(0, Vector2i(5, 4), HoleTile.new(&"water"))
	_tool.follow(_tab, Vector2.INF)
	assert_int(_tool.get_problem()).is_equal(LevelEditorRampTool.Problem.NONE)

	_tool.drag(Vector2(3.0, 3.0), false)
	assert_int(_tool.get_problem()).is_equal(LevelEditorRampTool.Problem.NO_TILE)
	assert_that(_tool.get_marked()).is_equal(Rect2i(3, 3, 1, 1))

	_tool.drag(Vector2(5.0, 4.0), false)
	assert_int(_tool.get_problem()).is_equal(LevelEditorRampTool.Problem.NO_FREE_SIDE)

	_start_from_the_low_deck()
	assert_int(_tool.get_problem()).is_equal(LevelEditorRampTool.Problem.SAME_LAYER)


func test_nothing_is_marked_while_it_erases() -> void:
	_tool.follow(_tab, Vector2.ZERO)
	assert_bool(_tool.get_marked().has_area()).is_true()

	_tool.drag(Vector2.ZERO, true)
	assert_bool(_tool.get_marked().has_area()).is_false()

	_tool.drag(Vector2.ZERO, false)
	assert_bool(_tool.get_marked().has_area()).is_true()


func test_erasing_in_the_middle_of_a_click_calls_it_off(
	at: Vector2, _test_parameters: Array = [[Vector2(3.0, 3.0)], [Vector2(1.3, 0.0)]]
) -> void:
	_tool.press(_tab, at, false)

	_tool.drag(at, true)
	_tool.release()

	assert_object(_tool.start).is_null()
	assert_bool(_tool.is_drawing()).is_false()


func test_the_tile_under_a_still_pointer_follows_the_level() -> void:
	_tool.follow(_tab, EAST)
	_tab.history.run(LevelCommandLibrary.place_tile(0, Vector2i(2, 1), HoleTile.new(&"floor")))
	_tool.follow(_tab, EAST)
	assert_int(_tool.free_sides & GridSide.EAST).is_equal(0)

	_tab.history.run(LevelCommandLibrary.remove_tile(0, Vector2i(1, 1)))
	_tool.follow(_tab, EAST)
	assert_int(_tool.get_problem()).is_equal(LevelEditorRampTool.Problem.NO_TILE)


func test_the_tile_under_the_pointer_is_that_of_the_layer_picked() -> void:
	_tool.follow(_tab, Vector2.ZERO)

	_tab.active_layer = 2
	_tool.follow(_tab, Vector2(6.0, 0.0))

	assert_that(_tool.tiles).is_equal(Rect2i(6, 0, 1, 1))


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
