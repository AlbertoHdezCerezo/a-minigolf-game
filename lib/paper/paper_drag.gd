class_name PaperDrag
extends Draggable
## A Draggable grabbed only on an area of a piece in a PaperStage, wherever the piece is and
## however it leans. FRONT-06, ARC-11.

## The piece it is grabbed on.
@export var piece: Node3D
## The area of the piece that takes a finger, in the piece's own pixels, y up.
@export var area: Rect2 = Rect2(-50.0, -50.0, 100.0, 100.0)


## Takes every press on the area, however quickly it follows the last: two taps are two presses.
func accepts(drag: DragData) -> bool:
	return _can_grab_at(drag.start_position)


## Whether [param screen_position] is on the area.
func has_point(screen_position: Vector2) -> bool:
	return area.has_point(PaperStage.point_on(piece, screen_position))


func _can_grab_at(screen_position: Vector2) -> bool:
	return piece != null and piece.is_visible_in_tree() and has_point(screen_position)
