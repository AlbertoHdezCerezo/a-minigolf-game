extends GdUnitTestSuite
## LevelEditorLoop with its Ramp tool, as the real scene and through the mouse: the tool's
## guides, the ramp it shows before it is added, and the handles that float over a ramp
## picked, which stay under the pointer, on the screen and between the pointer and the level.

const EDITOR: PackedScene = preload("res://scenes/core/level_editor/level_editor_loop.tscn")
const SAVED: String = "user://test_level_editor_loop_ramps"
const RAMP_TOOL: int = 2

var _loop: LevelEditorLoop
var _level: LevelData
var _outcomes: Array[StringName]


func before_test() -> void:
	_loop = auto_free(EDITOR.instantiate())
	# The test run keeps its window.
	_loop.window_size = Vector2i.ZERO
	_loop.documents.store = LevelStore.new(SAVED)
	_loop.biomes.library = BiomeLibrary.new([BiomeLibrary.SHIPPED_DIRECTORY, SAVED])
	add_child(_loop)
	_outcomes = []
	_loop.ended.connect(
		func(outcome: StringName, _data: Dictionary) -> void: _outcomes.append(outcome)
	)
	_loop.controller.enabled = true
	# A tile on layer 0 and one two layers up, four tiles east.
	_level = LevelData.new()
	_level.layers.append(LevelLayer.new())
	_level.layers.append(LevelLayer.new())
	_level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"floor"))
	_level.set_tile(2, Vector2i(4, 0), LevelTile.new(&"floor"))
	_loop.start({LevelEditorLoop.LEVEL: _level})
	_hud().tool_picked.emit(RAMP_TOOL)
	await get_tree().process_frame


func after_test() -> void:
	if DirAccess.dir_exists_absolute(SAVED):
		for file: String in DirAccess.get_files_at(SAVED):
			DirAccess.remove_absolute(SAVED.path_join(file))
		DirAccess.remove_absolute(SAVED)


func test_the_tool_joins_two_layers_and_floats_its_handles_over_the_ramp() -> void:
	assert_bool(_handles().visible).is_false()

	# A click on the tile picks it: it is filled, and its four free sides are drawn.
	_point(Vector2(0.0, 0.0), true)
	_release()
	await get_tree().process_frame
	assert_int(_hud().overlay.get_guide_areas().size()).is_equal(1)
	assert_int(_hud().overlay.get_guides().size()).is_equal(6)
	assert_int(_hud().overlay.get_strong_guides().size()).is_equal(2)
	# The side the pointer leans to is the one a click takes: the east one.
	_point(Vector2(0.4, 0.0))
	_point(Vector2(0.4, 0.0), true)
	_release()
	_loop.session.active_layer = 2
	_point(Vector2(4.0, 0.0), true)
	_release()
	_point(Vector2(3.6, 0.0))
	await get_tree().process_frame
	# The ramp shows before it is in the level, and its start stays filled, fainter.
	assert_int(_view().preview_ramp.to.side).is_equal(GridSide.WEST)
	assert_int(_hud().overlay.get_faint_guide_areas().size()).is_equal(1)
	assert_int(_level.ramps.size()).is_equal(0)
	_point(Vector2(3.6, 0.0), true)
	_release()
	await get_tree().process_frame

	assert_int(_level.ramps.size()).is_equal(1)
	assert_object(_view().preview_ramp).is_null()
	assert_str(_loop.session.history.undo_label()).is_equal("Add ramp")
	# Its outline is drawn and its handles float over it, clear of its highest point.
	assert_int(_hud().overlay.get_guide_outlines().size()).is_equal(1)
	assert_bool(_handles().visible).is_true()
	var middle: Vector2 = _view().screen_position(Vector3(0.5, 0.0625, 0.0))
	assert_float(_handles().position.x + _handles().size.x * 0.5).is_equal_approx(middle.x, 1.0)
	assert_float(_handles().position.y + _handles().size.y).is_less(middle.y)


func test_escape_puts_a_ramp_down_and_shift_and_a_click_remove_it() -> void:
	var middle: Vector2 = await _pick_a_ramp()

	# Esc puts the ramp down before it leaves the editor.
	_key(KEY_ESCAPE)
	await get_tree().process_frame
	assert_array(_outcomes).is_empty()
	assert_bool(_handles().visible).is_false()
	assert_int(_hud().overlay.get_guide_outlines().size()).is_equal(0)

	# With Shift the ramp under the pointer is marked for removal, and a click removes it.
	_mouse(middle, false, true)
	await get_tree().process_frame
	assert_int(_hud().overlay.get_guide_removals().size()).is_equal(1)
	_mouse(middle, true, true)
	_release()
	assert_int(_level.ramps.size()).is_equal(0)


func test_another_tool_puts_the_ramp_in_progress_and_the_handles_away() -> void:
	_point(Vector2(0.0, 0.0), true)
	_release()
	_point(Vector2(0.4, 0.0), true)
	_release()
	_loop.session.active_layer = 2
	_point(Vector2(4.0, 0.0), true)
	_release()
	await get_tree().process_frame
	assert_object(_view().preview_ramp).is_not_null()

	_hud().tool_picked.emit(0)
	await get_tree().process_frame

	assert_object(_view().preview_ramp).is_null()
	assert_int(_hud().floating.get_child_count()).is_equal(0)
	assert_int(_hud().overlay.get_strong_guides().size()).is_equal(0)
	assert_array(_hud().overlay.get_faint_guide_areas()).is_empty()
	# Back on the Ramp tool, it starts from the first step.
	_hud().tool_picked.emit(RAMP_TOOL)
	var tool: LevelEditorRampTool = _loop.active_tool
	assert_int(tool.get_step()).is_equal(LevelEditorRampTool.Step.START_TILES)


@warning_ignore("unused_parameter")
func test_a_slider_stays_under_the_pointer_that_drags_it(
	yaw: float, _test_parameters := [[45.0], [0.0], [-45.0], [135.0]]
) -> void:
	# A ramp round a corner: bending it moves its middle on the screen.
	_view().yaw_degrees = yaw
	await _pick_a_ramp(GridSide.NORTH)
	var slider: HSlider = _handles().find_child("Value", true, false)
	var knob: float = slider.get_theme_icon(&"grabber").get_width()
	var usable: float = slider.size.x - knob
	var grab := Vector2(
		slider.global_position.x + knob * 0.5 + slider.value * usable,
		slider.get_global_rect().get_center().y
	)
	var before: Vector2 = slider.global_position
	var share: float = slider.value

	_mouse(grab, true)
	await get_tree().process_frame
	for step: int in 10:
		_mouse(grab + Vector2(3.0 * (step + 1), 0.0), false, false, true)
		await get_tree().process_frame

	# Thirty pixels along the slider, and the slider where it was.
	assert_vector(slider.global_position).is_equal(before)
	assert_float(slider.value).is_equal_approx(share + 30.0 / usable, 0.03)
	_release()
	await get_tree().process_frame
	await get_tree().process_frame

	# Let go, it is one step of undo, and the handles go to where the ramp is now.
	assert_float(_level.ramps[0].curve).is_equal_approx(
		(share + 30.0 / usable) * LevelRamp.MAX_CURVE, 0.03
	)
	assert_str(_loop.session.history.undo_label()).is_equal("Tune ramp")
	_loop.session.undo()
	assert_float(_level.ramps[0].curve).is_equal(LevelEditorRampTool.NEW_CURVE)
	assert_bool(_loop.session.history.can_undo()).is_false()


func test_a_click_between_the_buttons_of_the_handles_does_not_reach_the_level() -> void:
	await _pick_a_ramp()
	var tool: LevelEditorRampTool = _loop.active_tool
	var first: Control = _handles().get_node("Buttons/Curvature")
	var second: Control = _handles().get_node("Buttons/Inclination")
	var pill: Control = _handles().get_node("Slider")
	var gaps: Array[Vector2] = [
		Vector2(
			(first.get_global_rect().end.x + second.global_position.x) * 0.5,
			first.get_global_rect().get_center().y
		),
		Vector2(
			pill.get_global_rect().get_center().x,
			(first.get_global_rect().end.y + pill.global_position.y) * 0.5
		),
	]

	for gap: Vector2 in gaps:
		_mouse(gap, true)
		_release()
		await get_tree().process_frame

		assert_int(tool.picked).is_equal(0)
		assert_bool(_handles().visible).is_true()


@warning_ignore("unused_parameter")
func test_the_handles_stay_on_the_screen_and_clear_of_the_top_bar(
	zoom: float,
	yaw: float,
	_test_parameters := [[1.0, 45.0], [3.0, 45.0], [3.0, -45.0], [2.0, 135.0]]
) -> void:
	await _pick_a_ramp()

	_view().zoom = zoom
	_view().yaw_degrees = yaw
	await get_tree().process_frame
	await get_tree().process_frame

	var room: Rect2 = _hud().floating.get_global_rect()
	var shown: Rect2 = _handles().get_global_rect()
	assert_bool(room.encloses(shown)).is_true()
	assert_float(shown.position.y).is_greater_equal(
		room.position.y + LevelEditorHud.TOP + LevelEditorWidgets.BAR_SIZE
	)


## Puts a ramp in the level, from [param side] of the low tile to the west of the high one,
## and picks it with a click on its middle. Returns where that is on the screen.
func _pick_a_ramp(side: int = GridSide.EAST) -> Vector2:
	var ramp := LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(0, 0, 1, 1), side),
		LevelRampEnd.new(2, Rect2i(4, 0, 1, 1), GridSide.WEST)
	)
	ramp.curve = LevelEditorRampTool.NEW_CURVE
	var edit: LevelEdit = _loop.session.begin("Add ramp")
	edit.add_ramp(ramp)
	_loop.session.commit(edit)
	_loop.session.history.clear()
	await get_tree().process_frame
	var shape := RampShape.new(ramp, _loop.session.tileset.grid)
	var middle: Vector2 = _view().screen_position(shape.centres[8])
	_mouse(middle, true)
	_release()
	await get_tree().process_frame
	await get_tree().process_frame
	return middle


## Moves the pointer to [param point] of the grid on the active layer, in cells, pressing
## the left button there when [param is_press].
func _point(point: Vector2, is_press: bool = false) -> void:
	var tile: float = _loop.session.tileset.grid.tile_size
	var height: float = _view().layer_height(_loop.session.active_layer)
	_mouse(_view().screen_position(Vector3(point.x * tile, height, point.y * tile)), is_press)


## Moves the pointer to [param at] of the screen: pressing the left button there when
## [param is_press], or with it held down when [param is_held].
func _mouse(
	at: Vector2, is_press: bool = false, has_shift: bool = false, is_held: bool = false
) -> void:
	var event: InputEventMouse
	if is_press:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = true
		event = button
	else:
		event = InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.shift_pressed = has_shift
	if is_held:
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	# In the viewport's own space: the window of a test run is stretched.
	get_viewport().push_input(event, true)


func _release() -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = false
	get_viewport().push_input(button, true)


func _key(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	get_viewport().push_input(event)


func _handles() -> Control:
	return _hud().floating.get_child(0)


func _view() -> LevelEditorView:
	return _loop.get_node("%LevelEditorView")


func _hud() -> LevelEditorHud:
	return _loop.get_node("%LevelEditorHud")
