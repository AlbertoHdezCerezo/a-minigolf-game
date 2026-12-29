class_name MenuController
extends LoopController
## The input of the menu: its DragInputRouter feeds the notebooks, what lies on them, and the
## level behind them. It also says where a mouse hovers; a finger never does.
## ARC-11, ARC-17, ARC-31.

## A mouse with no button down is at [param at], or out of the window: [constant Vector2.INF].
signal hovered(at: Vector2)

## Reads the drags of the menu: its Draggables connect to it.
@onready var drag_input_router: DragInputRouter = %DragInputRouter


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT and enabled:
		hovered.emit(Vector2.INF)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and motion.button_mask == 0:
		hovered.emit(motion.position)
