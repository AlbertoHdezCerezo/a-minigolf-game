class_name PaperController
extends LoopController
## The input of a part of the game made of paper, as the menu: its DragInputRouter feeds what lies
## there and the level behind it. It also says where a mouse hovers; a finger never does.
## ARC-11, ARC-17, ARC-31, ARC-38.

## A mouse with no button down is at [param at], or out of the window: [constant Vector2.INF].
signal hovered(at: Vector2)

## Reads the drags: the Draggables on the paper connect to it.
@onready var drag_input_router: DragInputRouter = %DragInputRouter


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT and enabled:
		hovered.emit(Vector2.INF)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and motion.button_mask == 0:
		hovered.emit(motion.position)
