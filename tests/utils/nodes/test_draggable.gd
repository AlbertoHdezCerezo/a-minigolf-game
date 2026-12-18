extends GdUnitTestSuite
## Draggable: takes a drag of the gesture it answers to, anywhere on screen. ARC-11.


func test_it_takes_a_drag_of_its_gesture() -> void:
	var draggable: Draggable = auto_free(Draggable.new())
	draggable.press_count = 2

	assert_bool(draggable.accepts(_drag(2))).is_true()


func test_it_turns_down_a_drag_of_another_gesture() -> void:
	var draggable: Draggable = auto_free(Draggable.new())
	draggable.press_count = 2

	assert_bool(draggable.accepts(_drag(1))).is_false()


func _drag(press_count: int) -> DragData:
	var drag := DragData.new()
	drag.press_count = press_count
	return drag
