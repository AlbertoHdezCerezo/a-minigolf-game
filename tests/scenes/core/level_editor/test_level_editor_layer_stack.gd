extends GdUnitTestSuite
## LevelEditorLayerStack: one row per layer, the highest on top and the active one in full,
## each control asks for its change, and a drag moves a layer up or down the stack.

var _stack: LevelEditorLayerStack
var _asked: Array[String]


func before_test() -> void:
	_stack = auto_free(LevelEditorLayerStack.new())
	add_child(_stack)
	_asked = []
	_stack.layer_picked.connect(func(index: int) -> void: _asked.append("pick %d" % index))
	_stack.layer_added.connect(func(index: int) -> void: _asked.append("add %d" % index))
	_stack.layer_removed.connect(func(index: int) -> void: _asked.append("remove %d" % index))
	_stack.layer_moved.connect(
		func(from: int, to: int) -> void: _asked.append("move %d %d" % [from, to])
	)
	_stack.layer_hidden_changed.connect(
		func(index: int, is_hidden: bool) -> void: _asked.append("hide %d %s" % [index, is_hidden])
	)
	_stack.drag_ended.connect(func() -> void: _asked.append("drag ended"))
	_stack.show_layers(3, 1, [false, false, true])


func test_the_rows_are_stacked_from_the_highest_layer_down() -> void:
	var names: Array[String] = []
	for child: Node in _stack.get_children():
		if not child.is_queued_for_deletion():
			names.append(String(child.name))

	assert_array(names).is_equal(["AddTopHolder", "Layer2", "Layer1", "Layer0", "AddBottomHolder"])


func test_each_control_asks_for_its_change() -> void:
	(_row(2).get_node("Pick") as BaseButton).pressed.emit()
	_button(2, "Eye").pressed.emit()
	_button(1, "Eye").pressed.emit()
	_button(0, "Remove").pressed.emit()
	(_stack.get_node("AddTopHolder/AddTop") as BaseButton).pressed.emit()
	(_stack.get_node("AddBottomHolder/AddBottom") as BaseButton).pressed.emit()

	assert_array(_asked).is_equal(
		["pick 2", "hide 2 false", "hide 1 true", "remove 0", "add 3", "add 0"]
	)


func test_a_hidden_layer_shows_the_eye_that_brings_it_back() -> void:
	assert_object(_button(2, "Eye").icon).is_same(
		LevelEditorIcons.texture(LevelEditorIcons.EYE_OFF)
	)
	assert_object(_button(1, "Eye").icon).is_same(LevelEditorIcons.texture(LevelEditorIcons.EYE))


func test_a_drag_moves_the_layer_one_place_for_every_row_crossed() -> void:
	_stack.start_drag(0, 300.0)

	_stack.drag_to(300.0 - LevelEditorLayerStack.ROW_HEIGHT * 2.4)

	assert_array(_asked).is_equal(["move 0 1", "move 1 2"])
	assert_bool(_stack.is_dragging()).is_true()

	_stack.drag_to(300.0 - LevelEditorLayerStack.ROW_HEIGHT * 0.9)

	assert_array(_asked).is_equal(["move 0 1", "move 1 2", "move 2 1"])
	_stack.end_drag()
	assert_bool(_stack.is_dragging()).is_false()
	assert_array(_asked).is_equal(["move 0 1", "move 1 2", "move 2 1", "drag ended"])


func test_ending_no_drag_says_nothing() -> void:
	_stack.end_drag()

	assert_array(_asked).is_empty()


func test_a_drag_ends_when_the_pointer_moves_with_no_button_held() -> void:
	# The button was let go outside the window: the game never saw the release.
	_stack.start_drag(0, 300.0)
	var held := InputEventMouseMotion.new()
	held.button_mask = MOUSE_BUTTON_MASK_LEFT
	held.global_position = Vector2(0.0, 300.0)
	get_viewport().push_input(held, true)
	assert_bool(_stack.is_dragging()).is_true()

	get_viewport().push_input(InputEventMouseMotion.new(), true)

	assert_bool(_stack.is_dragging()).is_false()
	assert_array(_asked).is_equal(["drag ended"])


func test_a_drag_stops_at_the_ends_of_the_stack() -> void:
	_stack.start_drag(2, 300.0)

	_stack.drag_to(100.0)

	assert_array(_asked).is_empty()
	_stack.end_drag()


func test_the_other_rows_fade_while_one_is_dragged() -> void:
	_stack.start_drag(1, 300.0)

	assert_float(_row(1).modulate.a).is_equal(1.0)
	assert_float(_row(0).modulate.a).is_equal(LevelEditorLayerStack.FADED)

	_stack.end_drag()

	assert_float(_row(0).modulate.a).is_equal(1.0)


func test_the_last_layer_stays_and_does_not_move() -> void:
	_stack.show_layers(1, 0, [false])
	await get_tree().process_frame

	assert_bool(_button(0, "Remove").disabled).is_true()
	assert_bool(_button(0, "Drag").disabled).is_true()


func test_showing_the_same_layers_again_keeps_the_rows() -> void:
	var row: Control = _row(1)

	_stack.show_layers(3, 1, [false, false, true])

	assert_object(_row(1)).is_same(row)


func _row(index: int) -> Control:
	return _stack.get_node("Layer%d" % index)


func _button(index: int, button_name: String) -> LevelEditorButton:
	return _row(index).get_node(button_name)
