extends GdUnitTestSuite
## Draggable: it takes a drag of the gesture it answers to, anywhere on screen; given a
## router, it bids for the drags offered and follows the one it takes; disabled, taken out of
## the tree or given another router mid-drag, it cancels its drag and lets go of it; every
## Draggable under a node can be given a router at once. ARC-11.

const STARTED: StringName = &"started"
const MOVED: StringName = &"moved"
const ENDED: StringName = &"ended"
const CANCELLED: StringName = &"cancelled"

var _router: DragInputRouter
var _draggable: Draggable
var _events: Array[StringName] = []
var _drag: DragData


func before_test() -> void:
	_router = auto_free(DragInputRouter.new())
	_draggable = auto_free(Draggable.new())
	add_child(_draggable)
	_draggable.router = _router
	_events = []
	_draggable.drag_started.connect(func(_d: DragData) -> void: _events.append(STARTED))
	_draggable.drag_moved.connect(func(_d: DragData) -> void: _events.append(MOVED))
	_draggable.drag_ended.connect(func(_d: DragData) -> void: _events.append(ENDED))
	_draggable.drag_cancelled.connect(func(_d: DragData) -> void: _events.append(CANCELLED))
	_drag = _a_drag(1)


func test_it_takes_a_drag_of_its_gesture() -> void:
	_draggable.press_count = 2

	assert_bool(_draggable.accepts(_a_drag(2))).is_true()


func test_it_turns_down_a_drag_of_another_gesture() -> void:
	_draggable.press_count = 2

	assert_bool(_draggable.accepts(_a_drag(1))).is_false()


func test_it_bids_for_a_drag_it_accepts_and_follows_it() -> void:
	_router.drag_offered.emit(_drag)
	_router.drag_started.emit(_drag)
	_router.drag_moved.emit(_drag)
	_router.drag_ended.emit(_drag)

	assert_object(_drag.taker).is_same(_draggable)
	assert_array(_events).contains_exactly([STARTED, MOVED, ENDED])


func test_it_does_not_bid_for_a_drag_of_another_gesture() -> void:
	var double_press: DragData = _a_drag(2)

	_router.drag_offered.emit(double_press)

	assert_object(double_press.taker).is_null()


func test_it_ignores_a_drag_another_draggable_took() -> void:
	var other: Draggable = auto_free(Draggable.new())
	other.priority = 5
	add_child(other)
	other.router = _router

	_router.drag_offered.emit(_drag)
	_router.drag_started.emit(_drag)
	_router.drag_moved.emit(_drag)

	assert_object(_drag.taker).is_same(other)
	assert_array(_events).is_empty()


func test_disabled_it_bids_for_nothing() -> void:
	_draggable.enabled = false

	_router.drag_offered.emit(_drag)

	assert_object(_drag.taker).is_null()


func test_disabled_mid_drag_it_cancels_its_drag_and_lets_go() -> void:
	_take_the_drag()

	_draggable.enabled = false
	_router.drag_moved.emit(_drag)

	assert_object(_drag.taker).is_null()
	assert_array(_events).contains_exactly([STARTED, CANCELLED])


func test_taken_out_of_the_tree_mid_drag_it_cancels_its_drag() -> void:
	_take_the_drag()

	remove_child(_draggable)

	assert_object(_drag.taker).is_null()
	assert_array(_events).contains_exactly([STARTED, CANCELLED])
	# Back in the tree, so the test leaves no node behind.
	add_child(_draggable)


func test_given_another_router_mid_drag_it_cancels_and_stops_listening() -> void:
	_take_the_drag()

	_draggable.router = null
	_router.drag_offered.emit(_drag)

	assert_object(_drag.taker).is_null()
	assert_array(_events).contains_exactly([STARTED, CANCELLED])


func test_a_cancelled_drag_reaches_the_one_that_took_it() -> void:
	_take_the_drag()

	_router.drag_cancelled.emit(_drag)

	assert_array(_events).contains_exactly([STARTED, CANCELLED])


func test_every_draggable_under_a_node_is_given_the_router() -> void:
	var root: Node = auto_free(Node.new())
	var branch := Node.new()
	var near := Draggable.new()
	var deep := Draggable3D.new()
	root.add_child(near)
	root.add_child(branch)
	branch.add_child(deep)
	add_child(root)

	Draggable.connect_all_in(root, _router)

	assert_object(near.router).is_same(_router)
	assert_object(deep.router).is_same(_router)


func _take_the_drag() -> void:
	_router.drag_offered.emit(_drag)
	_router.drag_started.emit(_drag)


func _a_drag(press_count: int) -> DragData:
	var drag := DragData.new()
	drag.press_count = press_count
	return drag


func test_another_router_is_announced() -> void:
	var draggable: Draggable = auto_free(Draggable.new())
	var router: DragInputRouter = auto_free(DragInputRouter.new())
	var changes: Array[bool] = []
	draggable.router_changed.connect(func() -> void: changes.append(true))

	draggable.router = router
	draggable.router = router
	draggable.router = null

	assert_int(changes.size()).is_equal(2)
