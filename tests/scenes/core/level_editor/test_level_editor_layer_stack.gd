extends GdUnitTestSuite
## LevelEditorLayerStack: one row per layer, the highest on top and the active one in full,
## and each control asks for its change.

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
	_stack.show_layers(3, 1, [false, false, true])


func test_the_rows_are_stacked_from_the_highest_layer_down() -> void:
	var names: Array[String] = []
	for child: Node in _stack.get_children():
		if not child.is_queued_for_deletion():
			names.append(String(child.name))

	assert_array(names).is_equal(["AddTop", "Layer2", "Layer1", "Layer0", "AddBottom"])


func test_the_active_layer_is_in_full_and_the_others_faded() -> void:
	assert_float(_row(1).modulate.a).is_equal(1.0)
	assert_float(_row(0).modulate.a).is_equal(LevelEditorLayerStack.FADED)
	assert_bool(_button(1, "Pick").button_pressed).is_true()
	assert_bool(_button(2, "Pick").button_pressed).is_false()


func test_each_control_asks_for_its_change() -> void:
	_button(2, "Pick").pressed.emit()
	_button(0, "Eye").pressed.emit()
	_button(2, "Eye").pressed.emit()
	_button(0, "Up").pressed.emit()
	_button(2, "Down").pressed.emit()
	_button(1, "Remove").pressed.emit()
	(_stack.get_node("AddTop") as Button).pressed.emit()
	(_stack.get_node("AddBottom") as Button).pressed.emit()

	(
		assert_array(_asked)
		. is_equal(
			[
				"pick 2",
				"hide 0 true",
				"hide 2 false",
				"move 0 1",
				"move 2 1",
				"remove 1",
				"add 3",
				"add 0",
			]
		)
	)


func test_the_ends_of_the_stack_can_not_move_further_and_the_last_layer_stays() -> void:
	assert_bool(_button(2, "Up").disabled).is_true()
	assert_bool(_button(0, "Down").disabled).is_true()
	assert_bool(_button(1, "Remove").disabled).is_false()

	_stack.show_layers(1, 0, [false])

	assert_bool(_button(0, "Remove").disabled).is_true()


func test_showing_the_same_layers_again_keeps_the_rows() -> void:
	var row: Control = _row(1)

	_stack.show_layers(3, 1, [false, false, true])

	assert_object(_row(1)).is_same(row)
	assert_bool(row.is_queued_for_deletion()).is_false()


func _row(index: int) -> Control:
	for child: Node in _stack.get_children():
		if child.name == "Layer%d" % index and not child.is_queued_for_deletion():
			var row: Control = child
			return row
	return null


func _button(index: int, button_name: String) -> Button:
	return _row(index).get_node(button_name)
