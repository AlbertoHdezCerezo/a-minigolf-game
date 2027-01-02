@abstract class_name LevelEditorTool
extends RefCounted
## A tool of the level editor: what the mouse does over the level while it is picked. It is
## told where on the grid the pointer is, in tiles on the layer being edited, where a cell's
## middle is at its coordinates: whoever owns it reads the mouse. It changes a level through
## its history only. EDIT-06, ARC-24.

## The button went down at [param point] of the level in [param tab]. The tool does its
## opposite when [param is_erasing].
@abstract func press(tab: LevelEditorTabData, point: Vector2, is_erasing: bool) -> void

## The pointer moved to [param point], with the button down or not.
@abstract func drag(point: Vector2, is_erasing: bool) -> void

## The button went up: ends the drag, and keeps what it did.
@abstract func release() -> void

## Calls off what is under way: the level is as it was before it.
@abstract func cancel() -> void

## Whether something is under way, for [method cancel] to call off.
@abstract func is_drawing() -> bool


## The level in [param _tab], or the layer being edited in it, changed. The pointer is at
## [param _point] of that layer: an infinite place before it has been over the level.
func follow(_tab: LevelEditorTabData, _point: Vector2) -> void:
	pass
