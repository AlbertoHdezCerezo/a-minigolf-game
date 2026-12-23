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
## The editor's view, for a tool that needs to know what shows where. The editor's loop
## sets it; a tool works without one.
var view: LevelEditorView
## Whether the tool removes in place of placing, without Shift held: its Erase option.
var is_erasing: bool = false
## The mouse pointer over the level while the tool is picked: a cross where a press draws.
var pointer_shape: Input.CursorShape = Input.CURSOR_CROSS
## The block of cells the drag in progress covers, on the active layer, shown with its size
## while the pointer is down. No size when the tool's drags cover no block.
var gesture_area: Rect2i = Rect2i()
## The words under the block: its size, after what the drag does when it is not drawing.
var gesture_note: String = ""
## Whether the drag in progress removes: its block is then shown in red.
var is_gesture_removing: bool = false
## Whether the tool's options are a whole picker, shown halfway down the screen, and not
## a few pills beside the tool's button.
var has_picker: bool = false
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
	gesture_area = Rect2i()
	if _edit != null:
		session.commit(_edit)
		_edit = null


## The gesture is called off: the level is as it was before it.
func cancel() -> void:
	_last_step = null
	gesture_area = Rect2i()
	if _edit != null:
		session.cancel(_edit)
		_edit = null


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


## The colour the tool's marked cells are outlined in.
func get_mark_color() -> Color:
	return Color.WHITE


## The few words written beside the tool's marked cells, [param count] of them.
func get_mark_note(_count: int) -> String:
	return ""


## Where the words about the tool's marked cells are written.
func get_mark_note_place() -> LevelEditorOverlay.NotePlace:
	return LevelEditorOverlay.NotePlace.BESIDE


## Adds the tool's own controls to [param _host], the column beside the tools.
func add_options(_host: Control) -> void:
	pass


## Whether a press or a drag removes: Shift is held, or the Erase option is on.
func erases(is_alternate: bool) -> bool:
	return is_alternate or is_erasing


## Adds the Draw and Erase pills to [param host], for a tool that does both. Erase is on
## in red, as what it does is drawn.
func add_mode_options(host: Control, is_small: bool = false) -> void:
	var group := ButtonGroup.new()
	var draw: LevelEditorButton = LevelEditorWidgets.toggle(
		"Draw", "Draw tiles", LevelEditorIcons.DRAW, is_small
	)
	draw.name = &"Draw"
	draw.button_group = group
	draw.set_pressed_no_signal(not is_erasing)
	draw.pressed.connect(func() -> void: is_erasing = false)
	host.add_child(draw)
	var erase: LevelEditorButton = LevelEditorWidgets.toggle(
		"Erase", "Erase tiles (or hold Shift)", LevelEditorIcons.ERASE, is_small
	)
	erase.name = &"Erase"
	erase.key_hint = "Shift"
	erase.on_color = LevelEditorLook.REMOVE
	erase.button_group = group
	erase.set_pressed_no_signal(is_erasing)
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


## Whether a drag to [param cell] with [param is_alternate] is the step the gesture is
## already on: the pointer moves many times inside one cell, and nothing changes.
func _is_same_step(cell: Vector2i, is_alternate: bool) -> bool:
	var step := Vector3i(cell.x, cell.y, 1 if is_alternate else 0)
	if _last_step is Vector3i and step == _last_step:
		return true
	_last_step = step
	return false
