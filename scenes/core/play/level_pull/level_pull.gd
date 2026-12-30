class_name LevelPull
extends Draggable
## A finger on the level behind the menu or a pause, wherever nothing on the paper takes it: it says
## when it is pulled far enough to be a shot, and when it was only tapped. FRONT-01, FRONT-02,
## FLOW-09, ARC-11.

## The finger moved far enough: it is a pull, not a tap. Said once.
signal pulled
## The finger lifted without a pull.
signal tapped

## How far a finger moves before it pulls.
@export_range(0.0, 60.0, 1.0, "suffix:px") var reach: float = 12.0

var _is_pulled: bool = false


func _ready() -> void:
	drag_started.connect(_on_drag_started.unbind(1))
	drag_moved.connect(_on_drag_moved)
	drag_ended.connect(_on_drag_ended.unbind(1))


## Takes every press, however quickly it follows the last: the tap that hurries the opening may
## come right before the shot.
func accepts(drag: DragData) -> bool:
	return _can_grab_at(drag.start_position)


func _on_drag_started() -> void:
	_is_pulled = false


func _on_drag_moved(drag: DragData) -> void:
	if _is_pulled or drag.start_position.distance_to(drag.position) <= reach:
		return
	_is_pulled = true
	pulled.emit()


func _on_drag_ended() -> void:
	if not _is_pulled:
		tapped.emit()
