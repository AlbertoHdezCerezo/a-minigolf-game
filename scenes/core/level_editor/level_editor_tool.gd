@abstract class_name LevelEditorTool
extends RefCounted
## One tool of the level editor: what a press, a drag and a release of the pointer do to the
## level, on the layer the session works on. A tool changes the level only through one edit
## per gesture, which shows while the pointer is down and is kept on release, so a gesture
## is one step of undo.
##
## The pointer comes as a point of the grid, in cells: (2.0, -1.0) is the middle of the cell
## (2, -1), and (2.5, -1.0) the middle of its east edge.

## What Draw and Erase say, wherever a tool offers the two.
const DRAW_HINT: String = "Draw tiles"
const ERASE_HINT: String = "Erase tiles (or hold Shift)"
const ERASE_KEY: String = "Shift"

## What the tool is called: the name of its button. A tool says what it is, down to
## `mark_note_place`, when it is made.
var label: String = ""
## The icon on its button, one of LevelEditorIcons.
var icon: StringName = &""
## What the tool does, shown when the pointer rests on its button.
var hint: String = ""
## The mouse pointer over the level while the tool is picked: a cross where a press draws.
var pointer_shape: Input.CursorShape = Input.CURSOR_CROSS
## Whether the tool's options are a whole picker, shown halfway down the screen, and not
## a few pills beside the tool's button.
var has_picker: bool = false
## Whether the tool's marked cells show something wrong: they are then outlined in red,
## and in the ink when not.
var are_marks_wrong: bool = false
## Where the words about the tool's marked cells are written.
var mark_note_place: LevelEditorOverlay.NotePlace = LevelEditorOverlay.NotePlace.BESIDE
## What the editor is working on.
var session: LevelEditorSession
## The editor's view, for a tool that needs to know what shows where. The editor's loop
## sets it; a tool works without one.
var view: LevelEditorView
## Whether the tool removes in place of placing, without Shift held: its Erase option.
var is_erasing: bool = false
## The block of cells the drag in progress covers, on the active layer, shown with its size
## while the pointer is down. No size when the tool's drags cover no block.
var gesture_area: Rect2i = Rect2i()
## The words under the block: its size, after what the drag does when it is not drawing.
var gesture_note: String = ""
## Whether the drag in progress removes: its block is then shown in red.
var is_gesture_removing: bool = false
## Lines the tool wants drawn faint over the level, as pairs of points of the world: the
## edges it could act on.
var guide_edges: PackedVector3Array = PackedVector3Array()
## Lines like `guide_edges`, drawn strong: the edges it acts on.
var guide_strong_edges: PackedVector3Array = PackedVector3Array()
## Areas the tool wants filled over the level, each a closed row of points of the world:
## what it has picked.
var guide_areas: Array[PackedVector3Array] = []
## Areas like `guide_areas`, filled fainter: what it picked before.
var guide_faint_areas: Array[PackedVector3Array] = []
## Outlines the tool wants drawn over the level, each a closed row of points of the world.
var guide_outlines: Array[PackedVector3Array] = []
## Where a red badge says that a click removes what is outlined, as points of the world:
## the outlines are then drawn in red too. Empty when a click removes nothing.
var guide_remove_at: PackedVector3Array = PackedVector3Array()
## A ramp the tool wants shown with the level before it is in it, or null.
var preview: LevelRamp
## The tool's own controls that float over the level, or null. The tool makes them with its
## options; the editor shows them while the tool is picked, and frees them after.
var floating: Control
## The points of the world the floating controls stay over: centred on the first, above
## the highest of them on the screen. Empty hides the controls.
var floating_over: PackedVector3Array = PackedVector3Array()

## The edit of the gesture in progress, or null between gestures.
var _edit: LevelEdit
# The cell the gesture in progress began on.
var _from: Vector2i
# The step the drag in progress is on, a cell with Shift up or down, once it took one.
var _step: Vector3i
var _has_step: bool = false


func _init(editor_session: LevelEditorSession) -> void:
	session = editor_session


## The cell that holds [param point] of the grid.
static func cell_of(point: Vector2) -> Vector2i:
	return Vector2i(point.round())


## The cells from [param from] to [param to], both included, as a rectangle.
static func area_between(from: Vector2i, to: Vector2i) -> Rect2i:
	var start := Vector2i(mini(from.x, to.x), mini(from.y, to.y))
	return Rect2i(start, (to - from).abs() + Vector2i.ONE)


## Every cell of [param area], a column at a time.
static func cells_of(area: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			cells.append(Vector2i(x, y))
	return cells


## The pointer went down on [param point]. [param is_alternate] says Shift is held: the
## tool's other action, which mostly removes.
@abstract func press(point: Vector2, is_alternate: bool) -> void


## The pointer moved to [param point] while it is down.
func drag(_point: Vector2, _is_alternate: bool) -> void:
	pass


## The pointer went up: the gesture's edit is kept.
func release() -> void:
	if _edit != null:
		session.commit(_edit)
	_end_gesture()


## The gesture is called off: the level is as it was before it.
func cancel() -> void:
	if _edit != null:
		session.cancel(_edit)
	_end_gesture()


## The pointer moved to [param point] while it is up. Returns whether what the tool shows
## over the level changed. Most tools show nothing of their own.
func hover(_point: Vector2, _is_alternate: bool) -> bool:
	return false


## Esc: steps back out of what the tool is in the middle of. Returns whether it was in the
## middle of anything: when not, Esc is for the editor.
func back_out() -> bool:
	if not _is_busy():
		return false
	cancel()
	return true


## The tool's picked piece is asked to turn a quarter turn (R). Most tools have none.
func rotate() -> void:
	pass


## The side of its cell the tool would act on at [param point], as a GridSide, or 0 when the
## tool acts on whole cells. The cursor shows that edge.
func edge_under(_point: Vector2) -> int:
	return 0


## The cells the tool wants marked while it is picked, each as (x, y, layer). Most tools
## mark none.
func marked_cells() -> Array[Vector3i]:
	return []


## The few words written beside the tool's marked cells, [param count] of them.
func get_mark_note(_count: int) -> String:
	return ""


## Adds the tool's own controls to [param _host], the column beside the tools.
func add_options(_host: Control) -> void:
	pass


## Whether a press or a drag removes: Shift is held, or the Erase option is on.
func erases(is_alternate: bool) -> bool:
	return is_alternate or is_erasing


## Adds the Draw and Erase pills to [param host], for a tool that does both. Erase is on
## in red, as what it does is drawn.
func add_mode_options(host: Control) -> void:
	var group := ButtonGroup.new()
	var draw: LevelEditorButton = LevelEditorWidgets.choice(
		group, "Draw", DRAW_HINT, LevelEditorIcons.DRAW, not is_erasing
	)
	draw.pressed.connect(func() -> void: is_erasing = false)
	host.add_child(draw)
	var erase: LevelEditorButton = LevelEditorWidgets.choice(
		group, "Erase", ERASE_HINT, LevelEditorIcons.ERASE, is_erasing
	)
	erase.key_hint = ERASE_KEY
	erase.on_color = LevelEditorLook.REMOVE
	erase.pressed.connect(func() -> void: is_erasing = true)
	host.add_child(erase)


## Whether a gesture is in progress.
func _is_busy() -> bool:
	return _edit != null


## Keeps the block the drag covers and the words under it: [param action] before its size,
## or its size alone.
func _show_gesture(area: Rect2i, action: String, is_removing: bool) -> void:
	gesture_area = area
	gesture_note = ("%s %d × %d" % [action, area.size.x, area.size.y]).strip_edges()
	is_gesture_removing = is_removing


## Begins the gesture's edit, called [param what], on the cell under [param point].
func _begin(point: Vector2, what: String = "") -> void:
	_from = cell_of(point)
	_edit = session.begin(what)


## Makes the gesture's edit again from nothing with [param change], announced once: a drag
## changes its mind at every step.
func _remake(change: Callable) -> void:
	_edit.batch(
		func() -> void:
			_edit.reset()
			change.call()
	)


## Takes the drag in progress to [param cell], with [param is_alternate]. Returns whether
## that is a step: the pointer moves many times inside one cell, and nothing changes.
func _takes_step(cell: Vector2i, is_alternate: bool) -> bool:
	var step := Vector3i(cell.x, cell.y, 1 if is_alternate else 0)
	if _has_step and step == _step:
		return false
	_step = step
	_has_step = true
	return true


## The gesture is over, kept or not.
func _end_gesture() -> void:
	_edit = null
	_has_step = false
	gesture_area = Rect2i()
