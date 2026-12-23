class_name LevelEditorOverlay
extends Control
## What the editor draws flat over its 3D view: the outline of the cell under the pointer,
## and the outlines of cells that are marked, with a few words beside the first. It draws
## only; the editor's loop says where things are on the screen.

const CURSOR_COLOR: Color = Color(1.0, 1.0, 1.0, 0.95)
const CURSOR_WIDTH: float = 2.0
const EDGE_WIDTH: float = 5.0
const MARK_WIDTH: float = 2.0
const DASH: float = 6.0
const NOTE_FONT_SIZE: int = 13
const NOTE_OFFSET: Vector2 = Vector2(10.0, -10.0)

## The cell under the pointer, as its corners on the screen, or the edge under it as its two
## ends, or empty for none.
var cursor: PackedVector2Array:
	set(value):
		cursor = value
		queue_redraw()

var _marks: Array[PackedVector2Array] = []
var _mark_color: Color = Color.WHITE
var _note: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Marks cells, each given as its corners on the screen, with dashed outlines in
## [param color], and writes [param note] beside the first of them.
func show_marks(outlines: Array[PackedVector2Array], color: Color, note: String = "") -> void:
	_marks = outlines
	_mark_color = color
	_note = note
	queue_redraw()


func get_marks() -> Array[PackedVector2Array]:
	return _marks


func get_note() -> String:
	return _note


func _draw() -> void:
	for outline: PackedVector2Array in _marks:
		for index: int in outline.size():
			var next: Vector2 = outline[(index + 1) % outline.size()]
			draw_dashed_line(outline[index], next, _mark_color, MARK_WIDTH, DASH)
	if not _marks.is_empty() and not _note.is_empty():
		var font: Font = get_theme_default_font()
		draw_string(
			font,
			_marks[0][0] + NOTE_OFFSET,
			_note,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			NOTE_FONT_SIZE,
			_mark_color
		)
	if cursor.size() == 2:
		draw_line(cursor[0], cursor[1], CURSOR_COLOR, EDGE_WIDTH, true)
	elif cursor.size() > 2:
		var closed: PackedVector2Array = cursor.duplicate()
		closed.append(cursor[0])
		draw_polyline(closed, CURSOR_COLOR, CURSOR_WIDTH, true)
