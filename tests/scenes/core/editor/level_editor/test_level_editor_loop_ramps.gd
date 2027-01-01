extends GdUnitTestSuite
## LevelEditorLoop, the ramp tool: the mouse joins two decks with a ramp that shows before it
## is added, Shift and a press on it remove it, the words beside the tool say what comes next,
## and Esc, the button or another tool start it over. EDIT-06, EDIT-09, ARC-24.

const LOOP: PackedScene = preload("res://scenes/core/editor/level_editor/level_editor_loop.tscn")
const TILE_TOOL: int = 0
const RAMP_TOOL: int = 1
const GRID: CourseGridData = preload("res://resources/core/tile_libraries/course_tiles.tres").grid

var _loop: LevelEditorLoop
var _hud: LevelEditorHud
var _options: LevelEditorRampOptions
var _view: LevelEditorView
var _hole: HoleData


## Two tiles, the second three cells to the east and two layers up.
func before_test() -> void:
	_loop = auto_free(LOOP.instantiate())
	# The levels saved on this computer are not the test's.
	_loop.library = HoleLibrary.new(
		PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY, "user://test_level_editor_loop"])
	)
	add_child(_loop)
	_loop.start()
	_loop.has_focus = true
	var tabs: LevelEditorTabs = _loop.get_node("%Tabs")
	tabs.new_requested.emit()
	_hud = tabs.get_hud()
	_view = _loop.get_node("%View")
	_hole = tabs.get_shown().hole
	_hole.add_layer(1)
	_hole.add_layer(2)
	_hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"floor"))
	_hole.set_tile(2, Vector2i(3, 0), HoleTile.new(&"floor"))
	_options = _hud.get_tools().get_options().get_child(RAMP_TOOL)
	_pick_tool(RAMP_TOOL)


func test_the_options_of_the_picked_tool_alone_show() -> void:
	var tiles: Control = _hud.get_tools().get_options().get_child(TILE_TOOL)
	assert_bool(_options.visible).is_true()
	assert_bool(tiles.visible).is_false()

	_pick_tool(TILE_TOOL)
	assert_bool(_options.visible).is_false()
	assert_bool(tiles.visible).is_true()


func test_the_mouse_joins_two_tiles_and_shift_removes_the_ramp() -> void:
	_join()
	assert_int(_hole.ramps.size()).is_equal(1)

	_button(_on_ramp(), true, true)
	assert_array(_hole.ramps).is_empty()

	_hud.undo_requested.emit()
	assert_int(_hole.ramps.size()).is_equal(1)


func test_shift_alone_says_which_ramp_a_press_removes() -> void:
	_join()
	_move(_on_ramp())
	assert_int(_to_remove()).is_equal(-1)

	_key(KEY_SHIFT)
	assert_int(_to_remove()).is_equal(0)

	_key(KEY_SHIFT, false)
	assert_int(_to_remove()).is_equal(-1)


func test_no_ramp_is_left_to_remove_after_undo_or_with_another_tool() -> void:
	_join()
	_move(_on_ramp(), true)
	assert_int(_to_remove()).is_equal(0)
	_hud.undo_requested.emit()
	assert_int(_to_remove()).is_equal(-1)

	_hud.redo_requested.emit()
	_move(_on_ramp(), true)
	_pick_tool(TILE_TOOL)
	assert_int(_to_remove()).is_equal(-1)


func test_the_ramp_to_remove_is_one_of_the_level_shown() -> void:
	_join()
	_move(_on_ramp(), true)
	var tabs: LevelEditorTabs = _loop.get_node("%Tabs")

	tabs.new_requested.emit()

	assert_int(_to_remove()).is_equal(-1)
	assert_object(_guide().tool.tab).is_same(tabs.get_shown())


func test_a_ramp_can_be_removed_before_anything_is_picked() -> void:
	_pick_tool(TILE_TOOL)
	_hole.add_ramp(
		HoleRamp.new(
			HoleRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.EAST),
			HoleRampEnd.new(2, Rect2i(3, 0, 1, 1), GridSide.WEST)
		)
	)
	_pick_tool(RAMP_TOOL)

	_move(_on_ramp(), true)

	assert_int(_to_remove()).is_equal(0)
	assert_object(_guide().tool.tab.hole).is_same(_hole)


func test_the_ramp_shows_while_the_mouse_is_over_a_tile_it_can_reach() -> void:
	_start()
	assert_array(await _shown_ramps()).is_empty()
	_edit_layer(2)

	_move(_at(Vector2(2.6, 0.0), 2))
	assert_array(await _shown_ramps()).is_not_empty()
	assert_array(_hole.ramps).is_empty()

	_move(_at(Vector2(0.0, 3.0), 2))
	assert_array(await _shown_ramps()).is_empty()


func test_the_same_ramp_is_not_baked_again_while_the_mouse_moves() -> void:
	_start()
	_edit_layer(2)
	_move(_at(Vector2(2.6, 0.0), 2))
	await get_tree().process_frame
	var before: HoleBuild = _view.get_build()

	_move(_at(Vector2(2.65, 0.0), 2))
	await get_tree().process_frame

	assert_object(_view.get_build()).is_same(before)


func test_another_tool_leaves_no_ramp_showing() -> void:
	_start()
	_edit_layer(2)
	_move(_at(Vector2(2.6, 0.0), 2))

	_pick_tool(TILE_TOOL)

	assert_array(await _shown_ramps()).is_empty()


func test_the_words_say_what_the_tool_waits_for() -> void:
	_hole.set_tile(0, Vector2i(0, 1), HoleTile.new(&"floor"))
	assert_str(_options.step_hint).is_equal("editor.ramp.start_tiles")
	assert_bool(_options.is_begun).is_false()

	_edit_layer(0)
	_button(_at(Vector2.ZERO, 0), true)
	_move(_at(Vector2(0.0, 1.0), 0), false, true)
	_button(_at(Vector2(0.0, 1.0), 0), false)
	assert_str(_options.step_hint).is_equal("editor.ramp.start_side")
	assert_bool(_options.is_begun).is_true()

	_click(_at(Vector2(0.4, 0.5), 0))
	assert_str(_options.step_hint).is_equal("editor.ramp.end_tiles")


func test_esc_and_the_button_start_the_ramp_over() -> void:
	_start()
	_key(KEY_ESCAPE)
	assert_bool(_options.is_begun).is_false()

	_start()
	_options.start_over_requested.emit()
	assert_bool(_options.is_begun).is_false()


func test_another_tool_and_another_level_leave_no_ramp_begun() -> void:
	_start()
	_pick_tool(TILE_TOOL)
	_pick_tool(RAMP_TOOL)
	assert_bool(_options.is_begun).is_false()

	_start()
	(_loop.get_node("%Tabs") as LevelEditorTabs).new_requested.emit()
	assert_bool(_options.is_begun).is_false()


func test_the_keys_of_the_tiles_do_nothing_with_the_ramp_tool() -> void:
	var tiles: LevelEditorTilesPanel = _hud.get_tools().get_options().get_child(TILE_TOOL)

	_key(KEY_T)
	_key(KEY_R)

	assert_bool(tiles.status.is_open).is_false()
	assert_int(tiles.status.quarter_turns).is_equal(0)


func test_each_tool_has_its_own_cursor() -> void:
	var tile_cursor: Node3D = _view.get_node("%Cursor")
	var ramp_cursor: Node3D = _view.get_node("%RampCursor")
	_edit_layer(0)
	_move(_at(Vector2.ZERO, 0))
	assert_bool(ramp_cursor.visible).is_true()
	assert_bool(tile_cursor.visible).is_false()

	_pick_tool(TILE_TOOL)
	assert_bool(ramp_cursor.visible).is_false()
	assert_bool(tile_cursor.visible).is_true()


## The stretches of ramps in the level as it shows, once it is baked again.
func _shown_ramps() -> Array[HoleRampPiece]:
	await get_tree().process_frame
	return _view.get_build().ramps


func _guide() -> LevelEditorRampGuide:
	return _hud.get_child(0)


func _to_remove() -> int:
	return _guide().tool.ramp_to_remove


## Where the middle of the level's ramp shows.
func _on_ramp() -> Vector2:
	var shape := HoleRampShape.new(_hole.ramps[0], GRID)
	return _on_screen(shape.centres[HoleRampShape.SEGMENTS / 2])


## Picks the east side of the low tile.
func _start() -> void:
	_edit_layer(0)
	_click(_at(Vector2(0.4, 0.0), 0))


func _join() -> void:
	_start()
	_edit_layer(2)
	_click(_at(Vector2(2.6, 0.0), 2))


func _pick_tool(index: int) -> void:
	_hud.get_tools().picked.emit(index)


## The stack lists the layers from the top.
func _edit_layer(layer: int) -> void:
	_hud.get_layers().layer_picked.emit(_hole.layers.size() - 1 - layer)


## Where [param place], in tiles on [param layer], shows.
func _at(place: Vector2, layer: int) -> Vector2:
	var tile: float = GRID.tile_size
	return _on_screen(Vector3(place.x * tile, layer * GRID.height_step, place.y * tile))


func _on_screen(point: Vector3) -> Vector2:
	return ScreenProjection.world_to_screen(get_viewport().get_camera_3d(), point)


func _click(at: Vector2) -> void:
	_move(at)
	_button(at, true)
	_button(at, false)


func _button(at: Vector2, is_pressed: bool, has_shift: bool = false) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = is_pressed
	button.shift_pressed = has_shift
	button.position = at
	get_viewport().push_input(button, true)


func _move(to: Vector2, has_shift: bool = false, is_pressed: bool = false) -> void:
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if is_pressed else 0
	motion.shift_pressed = has_shift
	motion.position = to
	get_viewport().push_input(motion, true)


func _key(keycode: Key, is_pressed: bool = true) -> void:
	# A new level waits for its name: the keys are for the level once it is not typed.
	get_viewport().gui_release_focus()
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = is_pressed
	get_viewport().push_input(key)
