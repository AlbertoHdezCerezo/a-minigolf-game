class_name Draggable
extends Node
## Lets its owner be dragged. It is given a DragInputRouter and connects to it: when the
## router offers a drag this accepts, it bids for it, and when it wins it passes the drag on
## through its own signals until the finger lifts. Grabbed anywhere on screen, unless a
## subclass narrows it. Disabled or taken out of the tree mid-drag, it cancels its drag.
## SHOT-01, SCN-04, ARC-11.

## The drag was taken: the finger went down.
signal drag_started(drag: DragData)
## The finger moved.
signal drag_moved(drag: DragData)
## The finger lifted: [member DragData.velocity] holds its speed.
signal drag_ended(drag: DragData)
## The drag stopped before the finger lifted: focus lost, the app paused, a second finger,
## the router turned off, or this was disabled or taken out of the tree.
signal drag_cancelled(drag: DragData)
## It was given another router, or none: for who follows every drag of its router.
signal router_changed

## The gesture this answers to: 1 for a press, 2 for a double press.
@export_range(1, 2) var press_count: int = 1
## Wins over the lower priorities that would also take a drag.
@export var priority: int = 0
## Off, it takes no drag, and gives up the one it holds.
@export var enabled: bool = true:
	set(value):
		enabled = value
		if not enabled:
			_give_up()

## The router this takes its drags from. Without one, it is never dragged.
var router: DragInputRouter:
	set(value):
		if router == value:
			return
		_give_up()
		if router:
			_set_connected(router, false)
		router = value
		if router:
			_set_connected(router, true)
		router_changed.emit()

## The drag this holds, or null.
var _held: DragData


## Gives [param to_router] to every Draggable under [param root], for whoever wires a part of
## the game to its input.
static func connect_all_in(root: Node, to_router: DragInputRouter) -> void:
	for node: Node in root.find_children("*", "Draggable", true, false):
		(node as Draggable).router = to_router


func _exit_tree() -> void:
	_give_up()


## Whether this takes [param drag]: the gesture matches and it starts where this can be grabbed.
func accepts(drag: DragData) -> bool:
	return drag.press_count == press_count and _can_grab_at(drag.start_position)


## Whether the owner can be grabbed at [param _screen_position]. Anywhere, unless a subclass
## narrows it.
func _can_grab_at(_screen_position: Vector2) -> bool:
	return true


func _set_connected(to_router: DragInputRouter, is_on: bool) -> void:
	var handlers: Dictionary[Signal, Callable] = {
		to_router.drag_offered: _on_router_drag_offered,
		to_router.drag_started: _on_router_drag_started,
		to_router.drag_moved: _on_router_drag_moved,
		to_router.drag_ended: _on_router_drag_ended,
		to_router.drag_cancelled: _on_router_drag_cancelled,
	}
	for event: Signal in handlers:
		if is_on:
			event.connect(handlers[event])
		else:
			event.disconnect(handlers[event])


## Cancels the drag this holds, if any, and lets go of it.
func _give_up() -> void:
	if _held == null:
		return
	var drag: DragData = _held
	_held = null
	drag.release()
	drag_cancelled.emit(drag)


func _on_router_drag_offered(drag: DragData) -> void:
	if enabled and is_inside_tree() and accepts(drag):
		drag.bid(self)


func _on_router_drag_started(drag: DragData) -> void:
	if drag.taker == self:
		_held = drag
		drag_started.emit(drag)


func _on_router_drag_moved(drag: DragData) -> void:
	if drag.taker == self:
		drag_moved.emit(drag)


func _on_router_drag_ended(drag: DragData) -> void:
	if drag.taker == self:
		_held = null
		drag_ended.emit(drag)


func _on_router_drag_cancelled(drag: DragData) -> void:
	if drag.taker == self:
		_held = null
		drag_cancelled.emit(drag)
