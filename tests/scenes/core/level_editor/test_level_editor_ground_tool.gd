extends GdUnitTestSuite
## LevelEditorGroundTool: a drag leaves the ground out under a rectangle, Shift puts it
## back, the slider sets the depth of the ground, and the open cells are marked.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

var _session: LevelEditorSession
var _tool: LevelEditorGroundTool


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_tool = LevelEditorGroundTool.new(_session)


func test_a_drag_leaves_the_ground_out_under_its_rectangle_as_one_step() -> void:
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(5.0, 5.0), false)
	_tool.drag(Vector2(2.0, 1.0), false)
	_tool.release()

	assert_int(_session.level.open_ground.size()).is_equal(6)
	assert_bool(_session.level.has_ground(Vector2i(2, 1))).is_false()
	assert_bool(_session.level.has_ground(Vector2i(3, 1))).is_true()
	assert_str(_session.history.undo_label()).is_equal("No ground")
	_session.undo()
	assert_int(_session.level.open_ground.size()).is_equal(0)


func test_shift_puts_solid_ground_back() -> void:
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(3.0, 0.0), false)
	_tool.release()

	_tool.press(Vector2(1.0, 0.0), true)
	_tool.drag(Vector2(2.0, 0.0), true)
	_tool.release()

	assert_int(_session.level.open_ground.size()).is_equal(2)
	assert_bool(_session.level.has_ground(Vector2i(1, 0))).is_true()
	assert_str(_session.history.undo_label()).is_equal("Solid ground")


func test_the_solid_mode_puts_solid_ground_back_without_shift() -> void:
	var host: VBoxContainer = auto_free(VBoxContainer.new())
	_tool.add_options(host)
	_session.level.set_ground(Vector2i(1, 0), false)
	assert_bool((host.get_node("None") as BaseButton).button_pressed).is_true()

	(host.get_node("Solid") as BaseButton).pressed.emit()
	_tool.press(Vector2(1.0, 0.0), false)

	assert_str(_tool.gesture_note).is_equal("Solid 1 × 1")
	_tool.release()
	assert_bool(_tool.is_solid).is_true()
	assert_bool(_session.level.has_ground(Vector2i(1, 0))).is_true()
	assert_bool(_tool.gesture_area.has_area()).is_false()


func test_the_block_of_a_drag_says_what_it_does() -> void:
	_tool.press(Vector2(0.0, 0.0), false)
	_tool.drag(Vector2(2.0, 1.0), false)
	assert_str(_tool.gesture_note).is_equal("No ground 3 × 2")
	assert_that(_tool.gesture_area).is_equal(Rect2i(0, 0, 3, 2))

	_tool.drag(Vector2(2.0, 0.0), true)
	assert_str(_tool.gesture_note).is_equal("Reset to solid 3 × 1")
	_tool.cancel()


func test_the_open_cells_are_marked_on_the_layer_of_their_lowest_tile() -> void:
	_session.level.layers.append(LevelLayer.new())
	_session.level.set_tile(1, Vector2i(2, 0), LevelTile.new(&"floor"))
	_session.level.set_ground(Vector2i(2, 0), false)
	_session.level.set_ground(Vector2i(5, 5), false)

	var marked: Array[Vector3i] = _tool.marked_cells()

	assert_array(marked).contains_exactly_in_any_order([Vector3i(2, 0, 1), Vector3i(5, 5, 0)])
	assert_bool(_tool.are_marks_wrong).is_false()
	assert_str(_tool.get_mark_note(2)).is_equal("No ground")
	assert_int(_tool.mark_note_place).is_equal(LevelEditorOverlay.NotePlace.CHIP)


func test_the_depth_is_set_as_one_step_of_undo() -> void:
	_tool.set_depth(4)

	assert_int(_session.level.ground_depth).is_equal(4)
	_session.undo()
	assert_int(_session.level.ground_depth).is_equal(16)


func test_the_slider_follows_an_undo_and_a_drag_of_it_is_called_off_with_the_tool() -> void:
	var host: VBoxContainer = auto_free(VBoxContainer.new())
	add_child(host)
	_tool.add_options(host)
	var slider: HSlider = host.find_child("Depth", true, false)

	_tool.set_depth(5)
	assert_float(slider.value).is_equal(5.0)
	_session.undo()
	assert_float(slider.value).is_equal(16.0)
	assert_str((host.find_child("DepthLabel", true, false) as Label).text).is_equal("16")

	slider.drag_started.emit()
	slider.value = 9.0
	assert_bool(_tool.back_out()).is_true()
	# The pointer is still down on the slider: what it does now changes nothing.
	slider.value = 3.0
	slider.drag_ended.emit(true)

	assert_bool(_tool.back_out()).is_false()
	assert_int(_session.level.ground_depth).is_equal(16)
	assert_float(slider.value).is_equal(16.0)
	assert_bool(_session.history.can_undo()).is_false()


func test_a_drag_of_the_depth_slider_is_one_step_and_shows_as_it_goes() -> void:
	var host: VBoxContainer = auto_free(VBoxContainer.new())
	add_child(host)
	_tool.add_options(host)
	var slider: HSlider = host.find_child("Depth", true, false)
	assert_float(slider.value).is_equal(16.0)

	slider.drag_started.emit()
	slider.value = 10.0
	slider.value = 6.0
	assert_int(_session.level.ground_depth).is_equal(6)
	slider.drag_ended.emit(true)

	assert_str((host.find_child("DepthLabel", true, false) as Label).text).is_equal("6")
	_session.undo()
	assert_int(_session.level.ground_depth).is_equal(16)
	assert_bool(_session.history.can_undo()).is_false()
