class_name Draggable
extends Node
## Lets its owner be dragged. The InputRouter offers each new drag to every enabled Draggable
## in GROUP, and the highest-priority one that accepts it receives its updates until the
## finger lifts. Grabbed anywhere on screen, unless a subclass narrows it. SHOT-01, SCN-04,
## ARC-11.

## The drag was taken: the finger went down.
signal drag_started(drag: DragData)
## The finger moved.
signal drag_moved(drag: DragData)
## The finger lifted: [member DragData.velocity] holds its speed.
signal drag_ended(drag: DragData)
## The drag stopped before the finger lifted: focus lost, the app paused or a second finger.
signal drag_cancelled(drag: DragData)

## The group the InputRouter looks in.
const GROUP: StringName = &"draggables"

## The gesture this answers to: 1 for a press, 2 for a double press.
@export_range(1, 2) var press_count: int = 1
## Wins over the lower priorities that would also take a drag.
@export var priority: int = 0
## Off, it is never offered a drag.
@export var enabled: bool = true


func _enter_tree() -> void:
	add_to_group(GROUP)


## Whether this takes [param drag]: the gesture matches and it starts where this can be grabbed.
func accepts(drag: DragData) -> bool:
	return drag.press_count == press_count and _can_grab_at(drag.start_position)


## Called by the InputRouter when this takes [param drag].
func begin(drag: DragData) -> void:
	drag_started.emit(drag)


## Called by the InputRouter when the finger of [param drag] moves.
func move(drag: DragData) -> void:
	drag_moved.emit(drag)


## Called by the InputRouter when the finger of [param drag] lifts.
func end(drag: DragData) -> void:
	drag_ended.emit(drag)


## Called by the InputRouter when [param drag] stops before the finger lifts.
func cancel(drag: DragData) -> void:
	drag_cancelled.emit(drag)


## Whether the owner can be grabbed at [param _screen_position]. Anywhere, unless a subclass
## narrows it.
func _can_grab_at(_screen_position: Vector2) -> bool:
	return true
