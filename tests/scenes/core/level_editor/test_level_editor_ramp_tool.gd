extends GdUnitTestSuite
## LevelEditorRampTool: a drag picks tiles, a click the free side nearest the pointer, the
## same again on another layer shows the ramp and then adds it as one step of undo; a click
## on a ramp picks it for its handles to tune or remove; Shift removes; Esc starts over.
## What it has picked follows the level, and is let go when the level no longer has it.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const TILE: float = 0.25
const STEP: float = 0.0625

var _session: LevelEditorSession
var _tool: LevelEditorRampTool
var _host: Control


func before_test() -> void:
	# Two tiles in a row on layer 0, and two in a column three layers up, four tiles east.
	var level := LevelData.new()
	for layer: int in 3:
		level.layers.append(LevelLayer.new())
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"floor"))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	level.set_tile(3, Vector2i(5, 0), LevelTile.new(&"floor"))
	level.set_tile(3, Vector2i(5, 1), LevelTile.new(&"floor"))
	_session = LevelEditorSession.new(TILESET)
	_session.open(level)
	_tool = LevelEditorRampTool.new(_session)
	_host = auto_free(Control.new())
	add_child(_host)
	_tool.add_options(_host)
	_host.add_child(_tool.floating)


func test_it_waits_for_the_tiles_the_ramp_starts_from() -> void:
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)
	assert_str(_shown_hint()).is_equal("Drag over the tiles the ramp starts from")
	assert_array(_tool.guide_areas).is_empty()
	assert_int(_tool.guide_edges.size()).is_equal(0)
	assert_object(_tool.preview).is_null()
	assert_bool(_tool.back_out()).is_false()
	assert_str(_tool.get_label()).is_equal("Ramp")


func test_a_drag_picks_the_tiles_under_it_and_shows_their_free_sides() -> void:
	# The drag goes wider than the tiles: what is picked is the tiles.
	_tool.press(Vector2(-1.0, -1.0), false)
	_tool.drag(Vector2(3.0, 1.0), false)
	assert_that(_tool.gesture_area).is_equal(Rect2i(-1, -1, 5, 3))
	_tool.release()

	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_SIDE)
	assert_str(_shown_hint()).is_equal("Click the edge the ramp leaves from")
	# The two tiles are one filled area, corner to corner.
	assert_int(_tool.guide_areas.size()).is_equal(1)
	assert_vector(_tool.guide_areas[0][0]).is_equal(Vector3(-0.5 * TILE, 0.0, -0.5 * TILE))
	assert_vector(_tool.guide_areas[0][2]).is_equal(Vector3(1.5 * TILE, 0.0, 0.5 * TILE))
	# All four sides are free: the first is the one a click would take, the rest are faint.
	assert_int(_tool.guide_strong_edges.size()).is_equal(2)
	assert_int(_tool.guide_edges.size()).is_equal(6)
	assert_vector(_tool.guide_strong_edges[0]).is_equal(Vector3(-0.5 * TILE, 0.0, -0.5 * TILE))
	assert_vector(_tool.guide_strong_edges[1]).is_equal(Vector3(1.5 * TILE, 0.0, -0.5 * TILE))
	assert_bool(_session.history.can_undo()).is_false()


func test_a_drag_over_no_tile_or_over_tiles_with_no_free_side_picks_nothing() -> void:
	_drag(Vector2i(8, 8), Vector2i(9, 9))
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)

	# A tile with a tile on each side of it has no side for a ramp.
	for cell: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0)]:
		_session.level.set_tile(0, cell, LevelTile.new(&"floor"))
	_drag(Vector2i(0, 0), Vector2i(0, 0))

	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)
	assert_array(_tool.guide_areas).is_empty()


func test_a_click_takes_the_free_side_nearest_the_pointer() -> void:
	_drag(Vector2i(0, 0), Vector2i(1, 0))
	assert_int(_tool.nearest_side(Vector2(1.4, 0.1))).is_equal(GridSide.EAST)
	assert_int(_tool.nearest_side(Vector2(0.5, 0.2))).is_equal(GridSide.SOUTH)

	# The side under the pointer is the strong one.
	assert_bool(_tool.hover(Vector2(1.4, 0.1), false)).is_true()
	assert_bool(_tool.hover(Vector2(1.45, 0.1), false)).is_false()
	assert_vector(_tool.guide_strong_edges[0]).is_equal(Vector3(1.5 * TILE, 0.0, -0.5 * TILE))
	_click(Vector2(1.4, 0.1))

	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.END_TILES)
	assert_str(_shown_hint()).is_equal("Pick another layer, then drag over the tiles to reach")
	# The side taken stays shown, with its tiles fainter than tiles just picked.
	assert_int(_tool.guide_strong_edges.size()).is_equal(2)
	assert_int(_tool.guide_edges.size()).is_equal(0)
	assert_array(_tool.guide_areas).is_empty()
	assert_int(_tool.guide_faint_areas.size()).is_equal(1)


func test_tiles_on_another_layer_show_the_ramp_and_a_click_adds_it() -> void:
	_take_the_east_side()
	_session.active_layer = 3
	_drag(Vector2i(5, 0), Vector2i(5, 1))

	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.END_SIDE)
	assert_str(_shown_hint()).is_equal("Click the edge to connect")
	_tool.hover(Vector2(4.6, 0.5), false)
	var shown: LevelRamp = _tool.preview
	assert_int(shown.from.side).is_equal(GridSide.EAST)
	assert_that(shown.to.cells).is_equal(Rect2i(5, 0, 1, 2))
	assert_int(shown.to.layer).is_equal(3)
	assert_int(shown.to.side).is_equal(GridSide.WEST)
	assert_float(shown.curve).is_equal(LevelEditorRampTool.NEW_CURVE)
	assert_float(shown.slope).is_equal(LevelEditorRampTool.NEW_SLOPE)
	# As wide as the shorter of its two sides.
	assert_float(shown.width).is_equal(1.0)
	assert_int(_session.level.ramps.size()).is_equal(0)

	_click(Vector2(4.6, 0.5))

	assert_int(_session.level.ramps.size()).is_equal(1)
	assert_bool(_session.level.ramps[0].equals(shown)).is_true()
	assert_object(_tool.preview).is_null()
	assert_int(_tool.picked).is_equal(0)
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.SHAPE)
	assert_str(_shown_hint()).is_equal("Shape the ramp with the icons above it")
	assert_array(_tool.guide_faint_areas).is_empty()
	assert_str(_session.history.undo_label()).is_equal("Add ramp")
	assert_array(LevelChecks.run(_session.level, TILESET)).extractv(extr("kind")).not_contains(
		[LevelIssue.LOOSE_RAMP]
	)
	_session.undo()
	assert_int(_session.level.ramps.size()).is_equal(0)
	assert_int(_tool.picked).is_equal(-1)


func test_a_ramp_joins_two_sides_and_never_a_side_to_itself() -> void:
	_take_the_east_side()

	# The same tiles again, and the same side.
	_drag(Vector2i(0, 0), Vector2i(1, 0))
	_tool.hover(Vector2(1.4, 0.0), false)
	assert_object(_tool.preview).is_null()
	_click(Vector2(1.4, 0.0))

	assert_int(_session.level.ramps.size()).is_equal(0)
	assert_bool(_session.history.can_undo()).is_false()


func test_a_click_on_a_ramp_picks_it_with_its_outline_and_its_handles_over_it() -> void:
	_add_ramp()
	assert_int(_tool.ramp_under(Vector2(3.0, 0.0))).is_equal(0)
	assert_int(_tool.ramp_under(Vector2(3.0, 2.0))).is_equal(-1)
	# A pointer that only passes over a ramp shows nothing.
	assert_bool(_tool.hover(Vector2(3.0, 0.0), false)).is_false()
	assert_array(_tool.guide_outlines).is_empty()

	_click(Vector2(3.0, 0.0))

	assert_int(_tool.picked).is_equal(0)
	assert_int(_tool.guide_outlines.size()).is_equal(1)
	assert_int(_tool.guide_outlines[0].size()).is_equal(2 * (RampShape.SEGMENTS + 1))
	# The handles float over the ramp's middle, clear of its whole outline.
	var shape := RampShape.new(_ramp(), TILESET.grid)
	assert_vector(_tool.floating_over[0]).is_equal(shape.centres[8])
	assert_int(_tool.floating_over.size()).is_equal(1 + 2 * (RampShape.SEGMENTS + 1))
	var slider: HSlider = _tool.floating.find_child("Value", true, false)
	assert_float(slider.value).is_equal_approx(0.5, 0.01)
	# A ramp picked again shows its curve first, whatever was open.
	var handles: LevelEditorRampHandles = _tool.floating
	handles.property = LevelEditorRampHandles.WIDTH
	_tool.back_out()
	_click(Vector2(3.0, 0.0))
	assert_str(String(handles.property)).is_equal("curve")


func test_a_drag_of_a_slider_is_one_step_and_its_controls_stay_put_meanwhile() -> void:
	_add_ramp()
	_click(Vector2(3.0, 0.0))
	var slider: HSlider = _tool.floating.find_child("Value", true, false)
	var handles: LevelEditorRampHandles = _tool.floating
	handles.property = LevelEditorRampHandles.WIDTH
	var over: PackedVector3Array = _tool.floating_over

	slider.drag_started.emit()
	slider.value = 0.0
	# The ramp is narrower now, but the slider must not move under the pointer.
	assert_float(_session.level.ramps[0].width).is_equal(0.5)
	assert_array(_tool.floating_over).is_equal(over)
	slider.value = 1.0
	slider.value = 0.0
	slider.drag_ended.emit(true)

	assert_array(_tool.floating_over).is_not_equal(over)
	assert_str(_session.history.undo_label()).is_equal("Tune ramp")
	_session.undo()
	assert_float(_session.level.ramps[0].width).is_equal(1.0)
	assert_bool(_session.history.can_undo()).is_false()

	# A value given at once, by the keyboard say, is a step of its own.
	handles.property = LevelEditorRampHandles.SLOPE
	slider.value = 1.0
	assert_float(_session.level.ramps[0].slope).is_equal(1.0)
	assert_bool(_session.history.can_undo()).is_true()


func test_a_drag_of_a_slider_called_off_changes_nothing_until_it_is_let_go() -> void:
	_add_ramp()
	_click(Vector2(3.0, 0.0))
	var slider: HSlider = _tool.floating.find_child("Value", true, false)

	slider.drag_started.emit()
	slider.value = 0.0
	_tool.cancel()
	assert_float(_session.level.ramps[0].curve).is_equal(0.45)
	assert_int(_tool.picked).is_equal(0)
	# The slider is still held: what it says is no change, and no step of undo.
	slider.value = 1.0
	slider.value = 0.2
	assert_float(_session.level.ramps[0].curve).is_equal(0.45)
	assert_bool(_session.history.can_undo()).is_false()
	slider.drag_ended.emit(true)
	assert_float(slider.value).is_equal_approx(0.5, 0.01)

	# A slider that goes away while it is held leaves no edit open behind it.
	_tool.floating.visible = true
	slider.drag_started.emit()
	slider.value = 0.0
	_tool.floating.visible = false
	assert_bool(_session.has_open_edit()).is_false()
	assert_float(_session.level.ramps[0].curve).is_equal(0.0)


func test_shift_shows_what_a_click_removes_and_puts_the_handles_away() -> void:
	_add_ramp()
	_click(Vector2(3.0, 0.0))
	assert_int(_tool.floating_over.size()).is_greater(0)

	assert_bool(_tool.hover(Vector2(3.0, 0.0), true)).is_true()

	# The ramp under the pointer is outlined with a badge at its middle, and nothing is
	# picked while Shift is down.
	assert_int(_tool.guide_outlines.size()).is_equal(1)
	assert_int(_tool.guide_remove_at.size()).is_equal(1)
	assert_int(_tool.floating_over.size()).is_equal(0)
	_tool.hover(Vector2(3.0, 2.0), true)
	assert_array(_tool.guide_outlines).is_empty()
	assert_int(_tool.guide_remove_at.size()).is_equal(0)
	_tool.hover(Vector2(3.0, 2.0), false)
	assert_int(_tool.guide_outlines.size()).is_equal(1)
	assert_int(_tool.floating_over.size()).is_greater(0)


func test_shift_and_a_click_or_the_handles_remove_a_ramp() -> void:
	_add_ramp()

	_tool.press(Vector2(3.0, 0.0), true)
	_tool.release()

	assert_int(_session.level.ramps.size()).is_equal(0)
	assert_str(_session.history.undo_label()).is_equal("Remove ramp")
	assert_int(_tool.guide_outlines.size()).is_equal(0)
	# Shift and a click beside every ramp does nothing.
	_tool.press(Vector2(3.0, 0.0), true)
	_tool.release()
	assert_str(_session.history.undo_label()).is_equal("Remove ramp")

	_session.undo()
	_click(Vector2(3.0, 0.0))
	var handles: LevelEditorRampHandles = _tool.floating
	handles.remove_requested.emit()

	assert_int(_session.level.ramps.size()).is_equal(0)
	assert_int(_tool.picked).is_equal(-1)
	assert_int(_tool.floating_over.size()).is_equal(0)


func test_the_ramp_picked_stays_picked_when_another_goes_and_not_when_it_is_hidden() -> void:
	# One ramp in the level, then a second made with the tool: the second is picked.
	_add_ramp()
	_drag(Vector2i(0, 0), Vector2i(1, 0))
	_click(Vector2(0.5, -0.4))
	_session.active_layer = 3
	_drag(Vector2i(5, 0), Vector2i(5, 1))
	_click(Vector2(5.0, 1.4))
	assert_int(_tool.picked).is_equal(1)
	var made: LevelRamp = _session.level.ramps[1]

	var edit: LevelEdit = _session.begin("Remove the first")
	edit.remove_ramp(0)
	_session.commit(edit)

	assert_int(_tool.picked).is_equal(0)
	assert_bool(_session.level.ramps[_tool.picked].equals(made)).is_true()

	# A ramp that is not drawn has no handles, and is not under the pointer.
	_session.set_layer_hidden(3, true)
	assert_int(_tool.picked).is_equal(-1)
	assert_int(_tool.floating_over.size()).is_equal(0)
	assert_int(_tool.ramp_under(Vector2(3.0, 0.0))).is_equal(-1)


func test_escape_starts_over_and_a_drag_called_off_keeps_what_was_picked() -> void:
	_take_the_east_side()
	# A drag over the next tiles is called off: the side taken stays taken.
	_tool.press(Vector2(5.0, 0.0), false)
	_tool.drag(Vector2(5.0, 1.0), false)
	_tool.cancel()
	_tool.release()
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.END_TILES)

	assert_bool(_tool.back_out()).is_true()

	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)
	assert_array(_tool.guide_faint_areas).is_empty()
	assert_int(_tool.guide_strong_edges.size()).is_equal(0)
	assert_bool(_tool.back_out()).is_false()
	assert_int(_session.level.ramps.size()).is_equal(0)


func test_tiles_picked_are_let_go_when_the_layer_changes_or_their_sides_fill_up() -> void:
	_drag(Vector2i(0, 0), Vector2i(0, 0))
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_SIDE)
	# The east side is taken by the next tile: three are left.
	assert_int(_tool.guide_edges.size() + _tool.guide_strong_edges.size()).is_equal(6)

	_session.active_layer = 1
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)

	_session.active_layer = 0
	_drag(Vector2i(0, 0), Vector2i(0, 0))
	var edit: LevelEdit = _session.begin("Close in")
	for cell: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0)]:
		edit.set_tile(0, cell, LevelTile.new(&"floor"))
	_session.commit(edit)
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)


func test_the_side_taken_follows_its_layer_and_is_let_go_with_its_tiles() -> void:
	_take_the_east_side()

	# A layer added under it: the tiles, and the side with them, are one layer up.
	var edit: LevelEdit = _session.begin("Add layer")
	edit.add_layer(0)
	_session.commit(edit)
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.END_TILES)
	assert_float(_tool.guide_strong_edges[0].y).is_equal(STEP)
	assert_float(_tool.guide_faint_areas[0][0].y).is_equal(STEP)

	# A tile beyond the side: no ramp can leave from it any more.
	edit = _session.begin("Fill")
	edit.set_tile(1, Vector2i(2, 0), LevelTile.new(&"floor"))
	_session.commit(edit)
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)
	assert_int(_tool.guide_strong_edges.size()).is_equal(0)

	# Another level in the editor: nothing picked is of this one.
	_session.undo()
	_take_the_east_side()
	_session.open(LevelData.new())
	assert_int(_tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)


func test_a_level_that_holds_all_the_ramps_it_can_takes_no_more() -> void:
	for index: int in LevelFile.MAX_RAMPS:
		_session.level.ramps.append(_ramp())
	_drag(Vector2i(0, 0), Vector2i(1, 0))
	_click(Vector2(1.0, -0.4))
	_session.active_layer = 3
	_drag(Vector2i(5, 0), Vector2i(5, 1))
	assert_str(_shown_hint()).is_equal("A level holds at most 64 ramps")

	_click(Vector2(5.0, -0.4))

	assert_int(_session.level.ramps.size()).is_equal(LevelFile.MAX_RAMPS)
	assert_bool(_session.history.can_undo()).is_false()


func _ramp() -> LevelRamp:
	var ramp := LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST),
		LevelRampEnd.new(3, Rect2i(5, 0, 1, 1), GridSide.WEST)
	)
	ramp.curve = 0.45
	return ramp


## Puts a ramp in the level from the east of the row to the west of the column.
func _add_ramp() -> void:
	var edit: LevelEdit = _session.begin("Add ramp")
	edit.add_ramp(_ramp())
	_session.commit(edit)
	_session.history.clear()


## Picks the two tiles of layer 0 and takes their east side.
func _take_the_east_side() -> void:
	_drag(Vector2i(0, 0), Vector2i(1, 0))
	_click(Vector2(1.4, 0.0))


func _drag(from: Vector2i, to: Vector2i) -> void:
	_tool.press(Vector2(from), false)
	_tool.drag(Vector2(to), false)
	_tool.release()


func _click(at: Vector2) -> void:
	_tool.press(at, false)
	_tool.release()


## The words of the step the tool shows in its options.
func _shown_hint() -> String:
	var words: Label = _host.find_child("Words", true, false)
	return words.text
