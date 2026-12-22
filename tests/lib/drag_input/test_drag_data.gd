extends GdUnitTestSuite
## DragData: who took the drag. The highest priority to bid keeps it; of two equal
## priorities, the first; released, nobody holds it. ARC-11.


func test_nobody_holds_a_new_drag() -> void:
	assert_object(DragData.new().taker).is_null()


func test_the_highest_priority_to_bid_keeps_the_drag() -> void:
	var drag := DragData.new()
	var low: Draggable = _a_draggable(0)
	var high: Draggable = _a_draggable(5)

	drag.bid(low)
	drag.bid(high)
	drag.bid(low)

	assert_object(drag.taker).is_same(high)


func test_of_two_equal_priorities_the_first_to_bid_keeps_the_drag() -> void:
	var drag := DragData.new()
	var first: Draggable = _a_draggable(1)

	drag.bid(first)
	drag.bid(_a_draggable(1))

	assert_object(drag.taker).is_same(first)


func test_released_nobody_holds_the_drag() -> void:
	var drag := DragData.new()
	drag.bid(_a_draggable(0))

	drag.release()

	assert_object(drag.taker).is_null()


func _a_draggable(priority: int) -> Draggable:
	var draggable: Draggable = auto_free(Draggable.new())
	draggable.priority = priority
	return draggable
