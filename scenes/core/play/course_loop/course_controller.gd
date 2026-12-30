class_name CourseController
extends LoopController
## The input on the way from one level to the next, when no level can be played: a press anywhere
## hurries it. FLOW-07, ARC-17, ARC-34.

## The player does not want to wait.
signal hurry_requested

@onready var _drag_input_router: DragInputRouter = %DragInputRouter


func _ready() -> void:
	_drag_input_router.drag_offered.connect(hurry_requested.emit.unbind(1))
