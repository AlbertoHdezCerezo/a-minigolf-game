class_name NotebookDrag
extends Draggable
## Takes a finger that goes down on a PaperNotebook, wherever it is and however it leans.
## FRONT-02, ARC-11.

@export var notebook: PaperNotebook


## Takes every press on it, however quickly it follows the last.
func accepts(drag: DragData) -> bool:
	return _can_grab_at(drag.start_position)


func _can_grab_at(screen_position: Vector2) -> bool:
	return notebook.is_visible_in_tree() and notebook.has_point(screen_position)
