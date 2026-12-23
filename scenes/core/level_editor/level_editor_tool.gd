@abstract class_name LevelEditorTool
extends RefCounted
## One tool of the level editor: what a press, a drag and a release of the pointer do to the
## level, on the layer the session works on. A tool changes the level only through one edit
## per gesture, which shows while the pointer is down and is kept on release, so a gesture
## is one step of undo.
##
## The pointer comes as a point of the grid, in cells: (2.0, -1.0) is the middle of the cell
## (2, -1), and (2.5, -1.0) the middle of its east edge.

## What the editor is working on.
var session: LevelEditorSession

## The edit of the gesture in progress, or null between gestures.
var _edit: LevelEdit
# The cell and the Shift of the last step of the drag, or null before its first step.
var _last_step: Variant = null


func _init(editor_session: LevelEditorSession) -> void:
	session = editor_session


## The cell that holds [param point] of the grid.
static func cell_of(point: Vector2) -> Vector2i:
	return Vector2i(point.round())


## The cells from [param from] to [param to], both included, as a rectangle.
static func area_between(from: Vector2i, to: Vector2i) -> Rect2i:
	var start := Vector2i(mini(from.x, to.x), mini(from.y, to.y))
	return Rect2i(start, (to - from).abs() + Vector2i.ONE)


## Every cell a straight stroke from [param from] to [param to] passes, both included, so a
## fast drag leaves no gap.
static func cells_between(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var steps: int = maxi(absi(to.x - from.x), absi(to.y - from.y))
	for step: int in steps + 1:
		var along: float = float(step) / steps if steps > 0 else 0.0
		cells.append(Vector2i(Vector2(from).lerp(Vector2(to), along).round()))
	return cells


## The name on the tool's button.
@abstract func get_label() -> String

## What the tool does, shown when the pointer rests on its button.
@abstract func get_hint() -> String

## The pointer went down on [param point]. [param is_alternate] says Shift is held: the
## tool's other action, which mostly removes.
@abstract func press(point: Vector2, is_alternate: bool) -> void


## The pointer moved to [param point] while it is down.
func drag(_point: Vector2, _is_alternate: bool) -> void:
	pass


## The pointer went up: the gesture's edit is kept.
func release() -> void:
	_last_step = null
	if _edit != null:
		session.commit(_edit)
		_edit = null


## The gesture is called off: the level is as it was before it.
func cancel() -> void:
	_last_step = null
	if _edit != null:
		session.cancel(_edit)
		_edit = null


## Whether a gesture is in progress.
func is_busy() -> bool:
	return _edit != null


## The tool's picked piece is asked to turn a quarter turn (R). Most tools have none.
func rotate() -> void:
	pass


## The side of its cell the tool would act on at [param point], as a GridSide, or 0 when the
## tool acts on whole cells. The cursor shows that edge.
func edge_under(_point: Vector2) -> int:
	return 0


## Adds the tool's options to [param host], a column beside the tools.
func add_options(_host: Control) -> void:
	pass


## Whether a drag to [param cell] with [param is_alternate] is the step the gesture is
## already on: the pointer moves many times inside one cell, and nothing changes.
func _is_same_step(cell: Vector2i, is_alternate: bool) -> bool:
	var step := Vector3i(cell.x, cell.y, 1 if is_alternate else 0)
	if _last_step is Vector3i and step == _last_step:
		return true
	_last_step = step
	return false
